import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_peer_profile_screen.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/l10n/app_localizations_context.dart';
import 'package:sanovabase_client/src/l10n/generated/app_localizations.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_peer_profile_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class _ProfilePort implements TelegramPeerProfilePort {
  @override
  Future<TelegramPeerProfile> getPeerProfile({
    int? chatId,
    int? userId,
    String? username,
  }) {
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
    expect(find.byType(Card), findsNothing);
  });

  testWidgets(
    'profile shows available conversation media without fabricating tabs',
    (WidgetTester tester) async {
      const mediaMessage = LocalMessageState(
        identity: MessageIdentity(chatId: ChatId(42), messageId: 7),
        originalText: '',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
        media: TelegramMediaAttachment(kind: TelegramMediaKind.photo),
      );
      const documentMessage = LocalMessageState(
        identity: MessageIdentity(chatId: ChatId(42), messageId: 8),
        originalText: 'specification.pdf',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
        media: TelegramMediaAttachment(kind: TelegramMediaKind.document),
      );
      const linkMessage = LocalMessageState(
        identity: MessageIdentity(chatId: ChatId(42), messageId: 9),
        originalText: 'https://example.com',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
        entities: [
          TelegramTextEntity(
            offset: 0,
            length: 19,
            kind: TelegramTextEntityKind.url,
            typeName: 'textEntityTypeUrl',
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: sanovabaseLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TelegramPeerProfileScreen(
            port: _ProfilePort(),
            mediaMessages: const [mediaMessage, documentMessage, linkMessage],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Media'), findsOneWidget);
      await tester.tap(find.text('Media'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.image_outlined), findsOneWidget);
      expect(find.byIcon(Icons.insert_drive_file_outlined), findsNothing);
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.insert_drive_file_outlined), findsOneWidget);
      await tester.tap(find.text('Links'));
      await tester.pumpAndSettle();
      expect(find.text('https://example.com'), findsOneWidget);
    },
  );
}
