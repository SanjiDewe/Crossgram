import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/app/settings_hub_screen.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_settings_screen.dart';
import 'package:sanovabase_client/src/l10n/app_localizations_context.dart';
import 'package:sanovabase_client/src/l10n/generated/app_localizations.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_session_port.dart';

final class _FakeSessionPort implements TelegramSessionPort {
  bool terminated = false;

  @override
  Future<List<TelegramActiveSession>> loadActiveSessions() async => [
    const TelegramActiveSession(
      id: 1,
      applicationName: 'Crossgram',
      applicationVersion: '1.0',
      deviceModel: 'Desktop',
      platform: 'Windows',
      systemVersion: '11',
      lastActiveUnixSeconds: 1700000000,
      isCurrent: true,
    ),
    const TelegramActiveSession(
      id: 2,
      applicationName: 'Telegram',
      applicationVersion: '10.0',
      deviceModel: 'Phone',
      platform: 'Android',
      systemVersion: '15',
      lastActiveUnixSeconds: 1690000000,
      isCurrent: false,
    ),
  ];

  @override
  Future<void> terminateSession({required int sessionId}) async {
    terminated = sessionId == 2;
  }
}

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

  testWidgets(
    'shows active Telegram devices and can terminate another device',
    (WidgetTester tester) async {
      final port = _FakeSessionPort();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: sanovabaseLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TelegramSettingsScreen(
            account: const TelegramAccount(
              userId: 7,
              displayName: 'Telegram User',
            ),
            connectionState: TelegramConnectionState.ready,
            sessionPort: port,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Devices'), findsOneWidget);
      expect(find.textContaining('Current session'), findsOneWidget);
      expect(find.text('Telegram'), findsNWidgets(2));
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();
      expect(find.text('Terminate this session?'), findsOneWidget);
      await tester.tap(find.text('Terminate session').last);
      await tester.pumpAndSettle();
      expect(port.terminated, isTrue);
    },
  );
}
