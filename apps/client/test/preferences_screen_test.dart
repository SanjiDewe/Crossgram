import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/subscription/infrastructure/backend_subscription_api.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/features/translation/presentation/preferences_screen.dart';

void main() {
  testWidgets(
    'shows free trial state and remaining daily and aggregate quotas',
    (tester) async {
      final overview = SubscriptionOverview(
        active: null,
        queued: const [],
        paidWaitingCapacity: const [],
        queueCapacity: 3,
        trial: FreeTrialSnapshot(
          status: 'active',
          startsAt: DateTime.utc(2026, 12, 1),
          endsAt: DateTime.utc(2026, 12, 8),
          quotas: const [
            QuotaSnapshot(
              kind: 'text_characters',
              limitUnits: 40000,
              consumedUnits: 39200,
              reservedUnits: 0,
              remainingUnits: 800,
            ),
            QuotaSnapshot(
              kind: 'stt_seconds',
              limitUnits: 1800,
              consumedUnits: 1710,
              reservedUnits: 0,
              remainingUnits: 90,
            ),
          ],
          dailyRequests: const [
            TrialDailyRequestSnapshot(
              kind: 'text',
              limitRequests: 15,
              usedRequests: 2,
              remainingRequests: 13,
            ),
            TrialDailyRequestSnapshot(
              kind: 'voice',
              limitRequests: 5,
              usedRequests: 1,
              remainingRequests: 4,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PreferencesScreen(
            preferences: TranslationPreferences(
              defaultTargetLanguage: 'English',
            ),
            subscription: overview,
          ),
        ),
      );

      expect(find.text('Free Trial'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(find.text('Crossgram'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text(
          '800 characters • 90 voice seconds • today: 13 text / 4 voice',
        ),
        find.byType(ListView),
        const Offset(0, 350),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          '800 characters • 90 voice seconds • today: 13 text / 4 voice',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('saves preferences and presents paid waiting capacity honestly', (
    tester,
  ) async {
    var saveCalls = 0;
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'English',
    );
    final overview = SubscriptionOverview(
      active: null,
      queued: const [],
      paidWaitingCapacity: [
        PaidWaitingCapacitySnapshot(
          planCode: 'starter',
          paidAt: DateTime.utc(2026, 1, 1),
          waitingPosition: 1,
        ),
      ],
      queueCapacity: 3,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PreferencesScreen(
          preferences: preferences,
          subscription: overview,
          onSave: () async => saveCalls += 1,
        ),
      ),
    );

    expect(
      find.text('Payment complete • waiting for capacity'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('translation-target-language')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Indonesian');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indonesian').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send translations directly'));
    await tester.tap(find.text('Save settings'));
    await tester.pump();

    expect(preferences.defaultTargetLanguage, 'Indonesian');
    expect(preferences.sendDirectly, isTrue);
    expect(saveCalls, 1);
    expect(find.text('Settings saved on this device.'), findsOneWidget);
  });

  testWidgets('per-chat save preserves the global target and other chats', (
    tester,
  ) async {
    final preferences = TranslationPreferences(defaultTargetLanguage: 'English')
      ..setChatTargetLanguage(const ChatId(1), 'Japanese');

    await tester.pumpWidget(
      MaterialApp(
        home: PreferencesScreen(
          preferences: preferences,
          chatId: const ChatId(1),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('translation-target-language')),
        matching: find.text('Japanese'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('translation-target-language')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Indonesian');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indonesian').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Automatically translate incoming messages'));
    await tester.tap(find.text('Save settings'));
    await tester.pump();

    expect(preferences.defaultTargetLanguage, 'English');
    expect(
      preferences.settingsFor(const ChatId(1)).targetLanguage,
      'Indonesian',
    );
    expect(
      preferences.settingsFor(const ChatId(1)).autoTranslateIncoming,
      isTrue,
    );
    expect(preferences.settingsFor(const ChatId(2)).targetLanguage, 'English');
  });

  testWidgets(
    'support actions use callbacks and report launcher failure safely',
    (tester) async {
      var telegramCalls = 0;
      var emailCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PreferencesScreen(
            preferences: TranslationPreferences(
              defaultTargetLanguage: 'English',
            ),
            onOpenSupportTelegram: () async {
              telegramCalls += 1;
              return true;
            },
            onOpenSupportEmail: () async {
              emailCalls += 1;
              return false;
            },
          ),
        ),
      );

      const telegramButton = ValueKey('support-telegram');
      const emailButton = ValueKey('support-email');
      final telegramFinder = find.byKey(telegramButton).first;
      final emailFinder = find.byKey(emailButton).first;
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(telegramFinder);
      await tester.pump();
      expect(telegramCalls, 1);

      await tester.tap(emailFinder);
      await tester.pump();
      expect(emailCalls, 1);
      expect(find.text('Could not open the requested app.'), findsOneWidget);
    },
  );
}
