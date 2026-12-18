import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_web_app_screen.dart';

void main() {
  test('Web App policy keeps navigation on the TDLib-provided HTTPS host', () {
    final origin = Uri.parse('https://bot.example/app');

    expect(
      TelegramWebAppPolicy.allows(
        origin,
        Uri.parse('https://bot.example/app/checkout'),
      ),
      isTrue,
    );
    expect(
      TelegramWebAppPolicy.allows(
        origin,
        Uri.parse('https://evil.example/exfiltrate'),
      ),
      isFalse,
    );
    expect(
      TelegramWebAppPolicy.allows(origin, Uri.parse('http://bot.example/app')),
      isFalse,
    );
  });
}
