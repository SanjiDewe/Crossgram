import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_authorization_port.dart';

final class TelegramAuthorizationViewState {
  const TelegramAuthorizationViewState({
    required this.authorization,
    this.busy = false,
    this.errorCode,
  });

  final TelegramAuthorizationState authorization;
  final bool busy;
  final String? errorCode;
}

final class TelegramAuthorizationController extends ChangeNotifier {
  TelegramAuthorizationController(this._authorization)
    : _state = TelegramAuthorizationViewState(
        authorization: _authorization.authorizationState,
      ) {
    _subscription = _authorization.authorizationStates.listen(_onState);
  }

  final TelegramAuthorizationPort _authorization;
  late final StreamSubscription<TelegramAuthorizationState> _subscription;
  TelegramAuthorizationViewState _state;
  bool _disposed = false;

  TelegramAuthorizationViewState get state => _state;

  Future<void> submitPhoneNumber(String value) =>
      _run(() => _authorization.submitPhoneNumber(value.trim()));

  Future<void> submitEmailAddress(String value) =>
      _run(() => _authorization.submitEmailAddress(value.trim()));

  Future<void> submitEmailCode(String value) =>
      _run(() => _authorization.submitEmailCode(value.trim()));

  Future<void> submitAuthenticationCode(String value) =>
      _run(() => _authorization.submitAuthenticationCode(value.trim()));

  Future<void> submitPassword(String value) =>
      _run(() => _authorization.submitPassword(value));

  Future<void> registerUser({
    required String firstName,
    required String lastName,
  }) => _run(
    () => _authorization.registerUser(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
    ),
  );

  Future<void> requestQrCodeAuthentication() =>
      _run(_authorization.requestQrCodeAuthentication);

  Future<void> cancelQrCodeAuthentication() =>
      _run(_authorization.cancelQrCodeAuthentication);

  Future<void> _run(Future<void> Function() operation) async {
    if (_state.busy) {
      return;
    }
    _setState(
      TelegramAuthorizationViewState(
        authorization: _state.authorization,
        busy: true,
      ),
    );
    try {
      await operation();
      if (!_disposed) {
        _setState(
          TelegramAuthorizationViewState(
            authorization: _authorization.authorizationState,
          ),
        );
      }
    } on ArgumentError {
      if (!_disposed) {
        _setError('input_invalid');
      }
    } on TelegramAuthorizationRequestFailure catch (error) {
      if (!_disposed) {
        final diagnostic =
            'tdlib_request_${_safeRequestType(error.requestType)}_${error.code}';
        debugPrint('[Crossgram authorization] $diagnostic');
        _setError('authorization_request_failed');
      }
    } on Object {
      if (!_disposed) {
        _setError('authorization_request_failed');
      }
    }
  }

  void _onState(TelegramAuthorizationState value) {
    if (_disposed) {
      return;
    }
    final errorCode = value is TelegramAuthorizationFailure
        ? 'tdlib_${value.diagnosticCode ?? value.code}'
        : null;
    _setState(
      TelegramAuthorizationViewState(
        authorization: value,
        errorCode: errorCode,
      ),
    );
  }

  void _setError(String code) {
    _setState(
      TelegramAuthorizationViewState(
        authorization: _state.authorization,
        errorCode: code,
      ),
    );
  }

  static String _safeRequestType(String value) {
    final normalized = value.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    return normalized.isEmpty ? 'unknown' : normalized;
  }

  void _setState(TelegramAuthorizationViewState value) {
    _state = value;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
