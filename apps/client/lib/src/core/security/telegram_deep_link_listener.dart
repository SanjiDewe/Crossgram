import 'dart:async';

import 'package:app_links/app_links.dart';

import 'telegram_deep_link_gate.dart';

/// Connects platform app-link events to the single-use Telegram callback gate.
///
/// The stream is injected so the security and delivery behavior can be tested
/// without requiring an Android, iOS, macOS, or Windows runtime.
final class TelegramDeepLinkListener {
  TelegramDeepLinkListener({
    required Uri redirectUri,
    required Future<void> Function(Uri callback) onCallback,
    Stream<Uri>? links,
  }) : _links = links ?? AppLinks().uriLinkStream,
       _gate = TelegramDeepLinkGate(
         redirectUri: redirectUri,
         onCallback: onCallback,
       );

  final Stream<Uri> _links;
  final TelegramDeepLinkGate _gate;
  StreamSubscription<Uri>? _subscription;

  bool get isListening => _subscription != null;

  void start() {
    if (_subscription != null) return;
    _subscription = _links.listen(
      (uri) {
        unawaited(_gate.handle(uri));
      },
      onError: (_) {
        // A malformed or unavailable platform event must not terminate the
        // listener. The coordinator remains the source of auth state/errors.
      },
    );
  }

  Future<void> stop() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }
}
