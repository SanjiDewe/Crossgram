import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_peer_profile_screen.dart';
import 'package:sanovabase_client/src/l10n/app_localizations_context.dart';
import 'package:sanovabase_client/src/l10n/generated/app_localizations.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_peer_profile_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class _ProfilePort implements TelegramPeerProfilePort {
  @override
  Future<TelegramPeerProfile> getPeerProfile({int? userId, String? username}) {
    return Future.value(
      const TelegramPeerProfile(
        title: 'Sanovabase Group',
        kind: TelegramPeerProfileKind.supergroup,
        username: 'sanovabase',
        description: 'A group for product discussion.',
        memberCount: 42,
        presence: TelegramUserPresence(TelegramUserPresenceKind.online),
      ),
    );
  }
}

void main() {
  testWidgets('profile uses a hero header and localized detail surface', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: sanovabaseLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TelegramPeerProfileScreen(port: _ProfilePort()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sanovabase Group'), findsOneWidget);
    expect(find.text('Supergrup'), findsOneWidget);
    expect(find.text('42 anggota'), findsOneWidget);
    expect(find.text('Nama pengguna'), findsOneWidget);
    expect(find.text('Deskripsi'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
  });
}
