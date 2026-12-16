import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/auth/application/telegram_authorization_controller.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_authorization_port.dart';

final class _FakeAuthorization implements TelegramAuthorizationPort {
  final states = StreamController<TelegramAuthorizationState>.broadcast();
  TelegramAuthorizationState current =
      const TelegramAuthorizationWaitPhoneNumber();
  String? phoneNumber;
  String? password;
  bool fail = false;
  bool failWithTdlib = false;

  @override
  TelegramAuthorizationState get authorizationState => current;

  @override
  Stream<TelegramAuthorizationState> get authorizationStates => states.stream;

  @override
  Future<void> submitPhoneNumber(String phoneNumber) async {
    if (failWithTdlib) {
      throw const _FakeTdlibFailure(
        code: 401,
        requestType: 'setAuthenticationPhoneNumber',
      );
    }
    if (fail) throw StateError('failure');
    this.phoneNumber = phoneNumber;
  }

  @override
  Future<void> submitPassword(String password) async {
    this.password = password;
  }

  @override
  Future<void> requestQrCodeAuthentication() async {}

  @override
  Future<void> cancelQrCodeAuthentication() async {
    current = const TelegramAuthorizationClosed();
  }

  @override
  Future<void> registerUser({
    required String firstName,
    required String lastName,
  }) async {}

  @override
  Future<void> submitAuthenticationCode(String code) async {}

  @override
  Future<void> submitEmailAddress(String emailAddress) async {}

  @override
  Future<void> submitEmailCode(String code) async {}
}

final class _FakeTdlibFailure implements TelegramAuthorizationRequestFailure {
  const _FakeTdlibFailure({required this.code, required this.requestType});

  @override
  final int code;

  @override
  final String requestType;
}

void main() {
  test('submits trimmed non-secret input and follows TDLib states', () async {
    final port = _FakeAuthorization();
    final controller = TelegramAuthorizationController(port);

    await controller.submitPhoneNumber(' +62812 ');
    expect(port.phoneNumber, '+62812');

    port.current = const TelegramAuthorizationWaitPassword(hint: 'hint');
    port.states.add(port.current);
    await Future<void>.delayed(Duration.zero);
    expect(
      controller.state.authorization,
      isA<TelegramAuthorizationWaitPassword>(),
    );

    await controller.submitPassword(' secret ');
    expect(port.password, ' secret ');
    controller.dispose();
    await port.states.close();
  });

  test('exposes only safe error code when request fails', () async {
    final port = _FakeAuthorization()..fail = true;
    final controller = TelegramAuthorizationController(port);

    await controller.submitPhoneNumber('+62812');

    expect(controller.state.errorCode, 'authorization_request_failed');
    expect(controller.state.busy, isFalse);
    controller.dispose();
    await port.states.close();
  });

  test(
    'keeps TDLib request diagnostics out of the user-facing error',
    () async {
      final port = _FakeAuthorization()..failWithTdlib = true;
      final controller = TelegramAuthorizationController(port);

      await controller.submitPhoneNumber('+62812');

      expect(controller.state.errorCode, 'authorization_request_failed');
      controller.dispose();
      await port.states.close();
    },
  );
}
