sealed class TelegramAuthorizationState {
  const TelegramAuthorizationState();
}

/// Safe metadata for a failed TDLib authorization request.
///
/// Implementations must not include phone numbers, OTPs, passwords, or other
/// credentials in this exception. The UI uses the request type and numeric
/// TDLib code to make startup failures diagnosable without exposing secrets.
abstract interface class TelegramAuthorizationRequestFailure
    implements Exception {
  int get code;

  String get requestType;
}

final class TelegramAuthorizationInitializing
    extends TelegramAuthorizationState {
  const TelegramAuthorizationInitializing();
}

final class TelegramAuthorizationWaitPhoneNumber
    extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitPhoneNumber();
}

final class TelegramAuthorizationWaitEmailAddress
    extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitEmailAddress();
}

final class TelegramAuthorizationWaitEmailCode
    extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitEmailCode();
}

final class TelegramAuthorizationWaitCode extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitCode();
}

final class TelegramAuthorizationWaitPassword
    extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitPassword({required this.hint});

  final String hint;
}

final class TelegramAuthorizationWaitOtherDevice
    extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitOtherDevice({required this.link});

  final Uri link;
}

final class TelegramAuthorizationWaitRegistration
    extends TelegramAuthorizationState {
  const TelegramAuthorizationWaitRegistration({
    required this.termsOfServiceText,
    required this.minimumUserAge,
  });

  final String termsOfServiceText;
  final int minimumUserAge;
}

final class TelegramAuthorizationUnsupported
    extends TelegramAuthorizationState {
  const TelegramAuthorizationUnsupported(this.tdlibState);

  final String tdlibState;
}

final class TelegramAuthorizationFailure extends TelegramAuthorizationState {
  const TelegramAuthorizationFailure({required this.code, this.diagnosticCode});

  final int code;
  final String? diagnosticCode;
}

final class TelegramAuthorizationReady extends TelegramAuthorizationState {
  const TelegramAuthorizationReady();
}

final class TelegramAuthorizationClosing extends TelegramAuthorizationState {
  const TelegramAuthorizationClosing();
}

final class TelegramAuthorizationClosed extends TelegramAuthorizationState {
  const TelegramAuthorizationClosed();
}

abstract interface class TelegramAuthorizationPort {
  Stream<TelegramAuthorizationState> get authorizationStates;

  TelegramAuthorizationState get authorizationState;

  Future<void> submitPhoneNumber(String phoneNumber);

  Future<void> submitEmailAddress(String emailAddress);

  Future<void> submitEmailCode(String code);

  Future<void> submitAuthenticationCode(String code);

  Future<void> submitPassword(String password);

  Future<void> registerUser({
    required String firstName,
    required String lastName,
  });

  Future<void> requestQrCodeAuthentication();

  /// Aborts a pending QR sign-in; TDLib closes the client and clears its local
  /// data before it can return to the phone-number authorization state.
  Future<void> cancelQrCodeAuthentication();
}
