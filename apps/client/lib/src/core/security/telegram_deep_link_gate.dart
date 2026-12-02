// The gate intentionally owns a private redirect boundary and accepts a
// public callback handler from the platform integration.
// ignore_for_file: prefer_initializing_formals

/// Accepts at most one callback for the active login attempt.
///
/// Platform plugins may deliver both an initial URI and a stream event for the
/// same callback. This gate prevents forwarding that duplicate to the
/// single-use authorization coordinator.
final class TelegramDeepLinkGate {
  TelegramDeepLinkGate({required Uri redirectUri, required this.onCallback})
    : _redirectUri = redirectUri;

  final Uri _redirectUri;
  final Future<void> Function(Uri callback) onCallback;
  bool _consumed = false;

  bool get consumed => _consumed;

  Future<bool> handle(Uri callback) async {
    if (_consumed || !_matchesRedirect(callback, _redirectUri)) {
      return false;
    }
    _consumed = true;
    await onCallback(callback);
    return true;
  }

  void reset() {
    _consumed = false;
  }

  static bool _matchesRedirect(Uri callback, Uri expected) =>
      callback.scheme == expected.scheme &&
      callback.host == expected.host &&
      callback.port == expected.port &&
      callback.path == expected.path &&
      callback.userInfo == expected.userInfo &&
      !callback.hasFragment;
}
