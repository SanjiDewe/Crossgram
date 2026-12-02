import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/telegram_deep_link_listener.dart';

void main() {
  test(
    'forwards only the first valid callback from the platform stream',
    () async {
      final controller = StreamController<Uri>();
      final callbacks = <Uri>[];
      final listener = TelegramDeepLinkListener(
        redirectUri: Uri.parse('sanovabase://auth/callback'),
        links: controller.stream,
        onCallback: (uri) async => callbacks.add(uri),
      );

      listener.start();
      final callback = Uri.parse(
        'sanovabase://auth/callback?code=one&state=state-one',
      );
      controller.add(callback);
      controller.add(callback);
      controller.add(Uri.parse('https://example.test/callback'));
      await Future<void>.delayed(Duration.zero);

      expect(callbacks, [callback]);
      expect(listener.isListening, isTrue);
      await listener.stop();
      await controller.close();
    },
  );

  test('start is idempotent and stop detaches the stream', () async {
    final controller = StreamController<Uri>();
    final callbacks = <Uri>[];
    final listener = TelegramDeepLinkListener(
      redirectUri: Uri.parse('sanovabase://auth/callback'),
      links: controller.stream,
      onCallback: (uri) async => callbacks.add(uri),
    );

    listener.start();
    listener.start();
    await listener.stop();
    controller.add(Uri.parse('sanovabase://auth/callback?code=x&state=y'));
    await Future<void>.delayed(Duration.zero);

    expect(callbacks, isEmpty);
    expect(listener.isListening, isFalse);
    await controller.close();
  });
}
