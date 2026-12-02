import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/subscription/infrastructure/backend_subscription_api.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/features/translation/presentation/preferences_screen.dart';

void main() {
  testWidgets('saves preferences and presents paid waiting capacity honestly', (
    tester,
  ) async {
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
    expect(find.text('Pengaturan tersimpan di sesi lokal.'), findsOneWidget);
  });
}
