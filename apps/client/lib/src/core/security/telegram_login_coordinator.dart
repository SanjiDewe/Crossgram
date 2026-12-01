import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../../telegram/application/telegram_identity_reader.dart';
import 'device_enrollment.dart';
import 'telegram_auth_port.dart';

enum TelegramLoginPhase {
  idle,
  starting,
  awaitingCallback,
  completing,
  authenticated,
  cancelled,
  failed,
}

final class TelegramLoginFlowError implements Exception {
  const TelegramLoginFlowError(this.code);

  final String code;

  @override
  String toString() => 'TelegramLoginFlowError($code)';
}

abstract interface class ExternalAuthorizationLauncher {
  Future<bool> open(Uri authorizationUrl);
}

abstract interface class TelegramLoginWorkflow {
  TelegramLoginPhase get phase;

  Future<void> start();

  Future<DeviceSessionTokens> handleCallback(Uri callback);

  void cancel();
}

final class PkcePair {
  const PkcePair({required this.verifier, required this.challenge});

  final String verifier;
  final String challenge;
}

final class PkceGenerator {
  PkceGenerator({List<int> Function()? randomBytes})
    : _randomBytes = randomBytes ?? _secureRandomBytes;

  final List<int> Function() _randomBytes;

  Future<PkcePair> create() async {
    final bytes = _randomBytes();
    if (bytes.length != 32) {
      throw const TelegramLoginFlowError('pkce_random_invalid');
    }
    final verifier = _base64Url(bytes);
    if (verifier.length != 43) {
      throw const TelegramLoginFlowError('pkce_verifier_invalid');
    }
    final digest = await Sha256().hash(utf8.encode(verifier));
    return PkcePair(verifier: verifier, challenge: _base64Url(digest.bytes));
  }

  static List<int> _secureRandomBytes() {
    final random = Random.secure();
    return List<int>.generate(32, (_) => random.nextInt(256), growable: false);
  }

  static String _base64Url(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}

final class TelegramLoginCoordinator implements TelegramLoginWorkflow {
  TelegramLoginCoordinator({
    required this._auth,
    required this._enrollmentFactory,
    required this._authorizationLauncher,
    required this._localTelegramIdentity,
    required Uri redirectUri,
    PkceGenerator? pkceGenerator,
    DateTime Function()? clock,
  }) : _redirectUri = _validateRedirectUri(redirectUri),
       _pkceGenerator = pkceGenerator ?? PkceGenerator(),
       _clock = clock ?? DateTime.now;

  final TelegramAuthPort _auth;
  final DeviceEnrollmentFactory _enrollmentFactory;
  final ExternalAuthorizationLauncher _authorizationLauncher;
  final LocalTelegramIdentityReader _localTelegramIdentity;
  final Uri _redirectUri;
  final PkceGenerator _pkceGenerator;
  final DateTime Function() _clock;

  TelegramLoginPhase _phase = TelegramLoginPhase.idle;
  _PendingLogin? _pending;

  @override
  TelegramLoginPhase get phase => _phase;

  @override
  Future<void> start() async {
    if (_phase == TelegramLoginPhase.starting ||
        _phase == TelegramLoginPhase.awaitingCallback ||
        _phase == TelegramLoginPhase.completing) {
      throw const TelegramLoginFlowError('login_already_active');
    }
    _phase = TelegramLoginPhase.starting;
    _pending = null;
    try {
      final pkce = await _pkceGenerator.create();
      final enrollment = await _enrollmentFactory.create();
      final attempt = await _auth.startTelegramLogin(
        redirectUri: _redirectUri.toString(),
        codeChallenge: pkce.challenge,
      );
      if (!attempt.expiresAt.isAfter(_clock().toUtc())) {
        throw const TelegramLoginFlowError('login_attempt_expired');
      }
      final opened = await _authorizationLauncher.open(
        attempt.authorizationUrl,
      );
      if (!opened) {
        throw const TelegramLoginFlowError('authorization_launch_failed');
      }
      _pending = _PendingLogin(
        pkce: pkce,
        enrollment: enrollment,
        attempt: attempt,
      );
      _phase = TelegramLoginPhase.awaitingCallback;
    } on Object {
      _pending = null;
      _phase = TelegramLoginPhase.failed;
      rethrow;
    }
  }

  @override
  Future<DeviceSessionTokens> handleCallback(Uri callback) async {
    final pending = _pending;
    if (_phase != TelegramLoginPhase.awaitingCallback || pending == null) {
      throw const TelegramLoginFlowError('login_callback_not_expected');
    }
    if (!_matchesRedirect(callback, _redirectUri)) {
      throw const TelegramLoginFlowError('login_callback_uri_mismatch');
    }
    if (!pending.attempt.expiresAt.isAfter(_clock().toUtc())) {
      _pending = null;
      _phase = TelegramLoginPhase.failed;
      throw const TelegramLoginFlowError('login_attempt_expired');
    }
    final states = callback.queryParametersAll['state'] ?? const [];
    final codes = callback.queryParametersAll['code'] ?? const [];
    final errors = callback.queryParametersAll['error'] ?? const [];
    if (errors.isNotEmpty) {
      _pending = null;
      _phase = TelegramLoginPhase.failed;
      throw const TelegramLoginFlowError('authorization_denied');
    }
    if (states.length != 1 ||
        codes.length != 1 ||
        codes.single.isEmpty ||
        !_constantTimeEquals(states.single, pending.attempt.state)) {
      throw const TelegramLoginFlowError('login_callback_invalid');
    }

    _phase = TelegramLoginPhase.completing;
    try {
      final challenge = await _auth.exchangeTelegramCode(
        state: pending.attempt.state,
        code: codes.single,
        codeVerifier: pending.pkce.verifier,
        redirectUri: _redirectUri.toString(),
        enrollment: pending.enrollment,
      );
      if (!challenge.expiresAt.isAfter(_clock().toUtc())) {
        throw const TelegramLoginFlowError('device_challenge_expired');
      }
      final localTelegramUserId = await _localTelegramIdentity
          .currentTelegramUserId();
      if (localTelegramUserId <= 0 ||
          localTelegramUserId != challenge.telegramUserId) {
        throw const TelegramLoginFlowError('telegram_identity_mismatch');
      }
      final tokens = await _auth.completeDeviceEnrollment(
        enrollment: pending.enrollment,
        challenge: challenge,
      );
      _pending = null;
      _phase = TelegramLoginPhase.authenticated;
      return tokens;
    } on Object {
      // The exchange endpoint is single-use. An ambiguous transport failure
      // cannot safely reuse the same state, verifier, or authorization code.
      _pending = null;
      _phase = TelegramLoginPhase.failed;
      rethrow;
    }
  }

  @override
  void cancel() {
    if (_phase != TelegramLoginPhase.awaitingCallback) {
      return;
    }
    _pending = null;
    _phase = TelegramLoginPhase.cancelled;
  }

  static Uri _validateRedirectUri(Uri value) {
    if (!value.hasScheme ||
        value.hasQuery ||
        value.hasFragment ||
        value.userInfo.isNotEmpty) {
      throw ArgumentError.value(value, 'redirectUri', 'invalid redirect URI');
    }
    return value;
  }

  static bool _matchesRedirect(Uri callback, Uri expected) {
    return callback.scheme == expected.scheme &&
        callback.host == expected.host &&
        callback.port == expected.port &&
        callback.path == expected.path &&
        callback.userInfo == expected.userInfo &&
        !callback.hasFragment;
  }

  static bool _constantTimeEquals(String first, String second) {
    var difference = first.length ^ second.length;
    final maximum = max(first.length, second.length);
    for (var index = 0; index < maximum; index++) {
      final firstUnit = index < first.length ? first.codeUnitAt(index) : 0;
      final secondUnit = index < second.length ? second.codeUnitAt(index) : 0;
      difference |= firstUnit ^ secondUnit;
    }
    return difference == 0;
  }
}

final class _PendingLogin {
  const _PendingLogin({
    required this.pkce,
    required this.enrollment,
    required this.attempt,
  });

  final PkcePair pkce;
  final PendingDeviceEnrollment enrollment;
  final TelegramLoginAttemptContract attempt;
}
