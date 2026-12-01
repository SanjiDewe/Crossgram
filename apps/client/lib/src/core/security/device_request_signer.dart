import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'authenticated_request_signer.dart';
import 'secure_secret_store.dart';

final class MissingDeviceCredentialError implements Exception {
  const MissingDeviceCredentialError(this.code);

  final String code;

  @override
  String toString() => 'MissingDeviceCredentialError($code)';
}

final class DeviceRequestSigner
    implements AuthenticatedRequestSigner, AuthenticatedRefreshSigner {
  DeviceRequestSigner({
    required this._secrets,
    DateTime Function()? clock,
    String Function()? jtiFactory,
    Ed25519? algorithm,
  }) : _clock = clock ?? DateTime.now,
       _jtiFactory = jtiFactory ?? _secureJti,
       _algorithm = algorithm ?? Ed25519();

  final SecureSecretStore _secrets;
  final DateTime Function() _clock;
  final String Function() _jtiFactory;
  final Ed25519 _algorithm;

  @override
  Future<AuthenticatedRequest> authorize({
    required String method,
    required String target,
  }) async {
    final normalizedMethod = method.trim().toUpperCase();
    if (normalizedMethod.isEmpty || !target.startsWith('/')) {
      throw ArgumentError('method and origin-relative target are required');
    }
    final accessToken = await _secrets.read(SecureSecret.internalAccessToken);
    if (accessToken == null || accessToken.isEmpty) {
      throw const MissingDeviceCredentialError('access_token_missing');
    }
    final sessionId = _accessTokenSessionId(accessToken);
    final tokenHash = await Sha256().hash(utf8.encode(accessToken));
    final proof = await _sign(<String, Object>{
      'iat': _clock().toUtc().millisecondsSinceEpoch ~/ 1000,
      'jti': _jtiFactory(),
      'htm': normalizedMethod,
      'htu': target,
      'ath': _encodeBase64Url(tokenHash.bytes),
      'sid': sessionId,
    });
    return AuthenticatedRequest(accessToken: accessToken, proof: proof);
  }

  @override
  Future<AuthenticatedRefreshRequest> authorizeRefresh() async {
    final accessToken = await _secrets.read(SecureSecret.internalAccessToken);
    final refreshToken = await _secrets.read(SecureSecret.internalRefreshToken);
    if (accessToken == null || accessToken.isEmpty) {
      throw const MissingDeviceCredentialError('access_token_missing');
    }
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const MissingDeviceCredentialError('refresh_token_missing');
    }
    final sessionId = _accessTokenSessionId(accessToken);
    final tokenHash = await Sha256().hash(utf8.encode(refreshToken));
    final proof = await _sign(<String, Object>{
      'iat': _clock().toUtc().millisecondsSinceEpoch ~/ 1000,
      'jti': _jtiFactory(),
      'htm': 'POST',
      'htu': '/v1/auth/refresh',
      'rth': _encodeBase64Url(tokenHash.bytes),
      'sid': sessionId,
    });
    return AuthenticatedRefreshRequest(
      refreshToken: refreshToken,
      proof: proof,
    );
  }

  Future<String> _sign(Map<String, Object> claims) async {
    final encodedPrivateKey = await _secrets.read(
      SecureSecret.devicePrivateKey,
    );
    if (encodedPrivateKey == null || encodedPrivateKey.isEmpty) {
      throw const MissingDeviceCredentialError('device_key_missing');
    }
    final privateKeyBytes = _decodeBase64Url(encodedPrivateKey);
    if (privateKeyBytes.length != 32) {
      throw const MissingDeviceCredentialError('device_key_invalid');
    }
    final headerSegment = _encodeJson({'alg': 'EdDSA', 'typ': 'JWT'});
    final payloadSegment = _encodeJson(claims);
    final signingInput = '$headerSegment.$payloadSegment';
    final keyPair = await _algorithm.newKeyPairFromSeed(privateKeyBytes);
    final signature = await _algorithm.sign(
      utf8.encode(signingInput),
      keyPair: keyPair,
    );
    return '$signingInput.${_encodeBase64Url(signature.bytes)}';
  }

  static String _accessTokenSessionId(String token) {
    final segments = token.split('.');
    if (segments.length != 3) {
      throw const MissingDeviceCredentialError('access_token_invalid');
    }
    try {
      final payload = jsonDecode(utf8.decode(_decodeBase64Url(segments[1])));
      if (payload is! Map<String, Object?>) {
        throw const FormatException('JWT payload is not an object');
      }
      final sessionId = payload['sid'];
      if (sessionId is! String || !_uuidPattern.hasMatch(sessionId)) {
        throw const FormatException('JWT sid is invalid');
      }
      return sessionId;
    } on MissingDeviceCredentialError {
      rethrow;
    } on Object {
      throw const MissingDeviceCredentialError('access_token_invalid');
    }
  }

  static String _encodeJson(Map<String, Object> value) =>
      _encodeBase64Url(utf8.encode(jsonEncode(value)));

  static String _encodeBase64Url(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static List<int> _decodeBase64Url(String value) {
    try {
      return base64Url.decode(base64Url.normalize(value));
    } on FormatException {
      throw const MissingDeviceCredentialError('credential_encoding_invalid');
    }
  }

  static String _secureJti() {
    final random = Random.secure();
    return _encodeBase64Url(
      List<int>.generate(24, (_) => random.nextInt(256), growable: false),
    );
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );
}
