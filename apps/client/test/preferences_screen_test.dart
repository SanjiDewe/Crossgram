import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/subscription/infrastructure/backend_subscription_api.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/features/translation/presentation/preferences_screen.dart';

void main() {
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
      find.text('Pembayaran selesai • menunggu kapasitas'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Indonesian');
    await tester.tap(find.text('Kirim terjemahan langsung'));
    await tester.tap(find.text('Simpan pengaturan'));
    await tester.pump();

    expect(preferences.defaultTargetLanguage, 'Indonesian');
    expect(preferences.sendDirectly, isTrue);
    expect(saveCalls, 1);
    expect(find.text('Pengaturan tersimpan secara lokal.'), findsOneWidget);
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

    expect(find.widgetWithText(TextField, 'Japanese'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Indonesian');
    await tester.tap(find.text('Terjemahkan pesan masuk otomatis'));
    await tester.tap(find.text('Simpan pengaturan'));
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
      expect(find.text('Aplikasi tujuan tidak dapat dibuka.'), findsOneWidget);
    },
  );
}
