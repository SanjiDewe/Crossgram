import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/app/settings_hub_screen.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_settings_screen.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

void main() {
  testWidgets(
    'keeps Telegram settings separate from app and backend settings',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsHubScreen(
            telegramSettingsBuilder: (_) => const TelegramSettingsScreen(
              account: TelegramAccount(userId: 7, displayName: 'Telegram User'),
              connectionState: TelegramConnectionState.ready,
            ),
            applicationSettingsBuilder: (_) =>
                const Scaffold(body: Text('Crossgram / Backend settings')),
          ),
        ),
      );

      expect(find.text('Telegram'), findsOneWidget);
      expect(find.text('Crossgram / Backend'), findsOneWidget);

      await tester.tap(find.text('Telegram').last);
      await tester.pumpAndSettle();

      expect(find.text('Telegram session'), findsOneWidget);
      expect(find.text('Crossgram / Backend settings'), findsNothing);
    },
  );
}
