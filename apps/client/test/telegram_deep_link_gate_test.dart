import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/telegram_deep_link_gate.dart';

void main() {
  test(
    'accepts the expected callback once and rejects duplicates or other URIs',
    () async {
      final callbacks = <Uri>[];
      final gate = TelegramDeepLinkGate(
        redirectUri: Uri.parse('sanovabase://auth/callback'),
        onCallback: (callback) async => callbacks.add(callback),
      );
      final expected = Uri.parse(
        'sanovabase://auth/callback?code=one&state=state-one',
      );

      expect(
        await gate.handle(Uri.parse('https://example.test/callback')),
        isFalse,
      );
      expect(await gate.handle(expected), isTrue);
      expect(await gate.handle(expected), isFalse);
      expect(callbacks, [expected]);
      expect(gate.consumed, isTrue);

      gate.reset();
      expect(await gate.handle(expected), isTrue);
      expect(callbacks, [expected, expected]);
    },
  );

  test('rejects a fragment on a callback URI', () async {
    final gate = TelegramDeepLinkGate(
      redirectUri: Uri.parse('sanovabase://auth/callback'),
      onCallback: (_) async {},
    );

    expect(
      await gate.handle(
        Uri.parse('sanovabase://auth/callback?code=x&state=y#fragment'),
      ),
      isFalse,
    );
  });
}
