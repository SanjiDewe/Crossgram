import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sanovabase_client/src/app/sanovabase_app.dart';
import 'package:sanovabase_client/src/app/application_language_controller.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/features/auth/application/account_unlink_controller.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_history_state.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/chat/presentation/chat_list_screen.dart';
import 'package:sanovabase_client/src/features/chat/presentation/chat_screen.dart';
import 'package:sanovabase_client/src/features/chat/presentation/telegram_formatted_text.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_api.dart';
import 'package:sanovabase_client/src/features/subscription/infrastructure/backend_subscription_api.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_sticker_models.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_member_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_message_capabilities_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_footer_state.dart';

final class WidgetUnlink implements AccountUnlinkPort {
  int calls = 0;

  @override
  Future<AccountUnlinkResult> unlink({required bool confirmed}) async {
    calls += 1;
    return const AccountUnlinkResult(
      backendRevoked: true,
      telegramDeletion: LocalTelegramDeletionResult(
        databaseDeleted: true,
        encryptionKeyDeleted: true,
        cacheDeleted: true,
      ),
      secretDeletion: SecretDeletionResult(
        deleted: {
          SecureSecret.devicePrivateKey,
          SecureSecret.tdlibDatabaseEncryptionKey,
          SecureSecret.internalAccessToken,
          SecureSecret.internalRefreshToken,
        },
        remaining: {},
      ),
    );
  }
}

final class _WidgetLanguageStorage implements SecureStoragePort {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  testWidgets('shows realtime typing status below the profile and in chat', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(
          title: 'Typing user',
          connectionState: TelegramConnectionState.ready,
          messages: [],
          activity: TelegramChatActivityKind.typing,
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Text && widget.data?.startsWith('typing') == true,
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('does not render a composer while channel permissions load', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(
          title: 'Read-only channel',
          chatKind: TelegramChatKind.channel,
          connectionState: TelegramConnectionState.ready,
          messages: [],
          canSendText: false,
          canSendMedia: false,
          canSendVoiceNote: false,
          footerState: TelegramChatFooterState.loading,
        ),
      ),
    );

    expect(find.byType(TextField), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('replaces a restricted channel composer with an info bar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(
          title: 'Restricted channel',
          chatKind: TelegramChatKind.channel,
          connectionState: TelegramConnectionState.ready,
          messages: [],
          canSendText: false,
          canSendMedia: false,
          canSendVoiceNote: false,
          footerState: TelegramChatFooterState.restricted,
        ),
      ),
    );

    expect(find.byType(TextField), findsNothing);
    expect(
      find.text('Sending messages is disabled by the group administrators.'),
      findsOneWidget,
    );
  });

  testWidgets('group message shows TDLib sender identity', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(
          title: 'QA group',
          chatKind: TelegramChatKind.supergroup,
          connectionState: TelegramConnectionState.ready,
          messages: [
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(500), messageId: 501),
              originalText: 'hello',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              sender: TelegramMessageSender(
                kind: TelegramSenderKind.user,
                id: 9001,
                displayName: 'QA Sender',
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.text('QA Sender'), findsOneWidget);
    expect(find.text('hello'), findsOneWidget);
  });

  testWidgets('group message shows the TDLib member role', (
    WidgetTester tester,
  ) async {
    const message = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(500), messageId: 502),
      originalText: 'owner message',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.synchronized,
      sender: TelegramMessageSender(
        kind: TelegramSenderKind.user,
        id: 9002,
        displayName: 'Group Owner',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'QA group',
          chatKind: TelegramChatKind.supergroup,
          connectionState: TelegramConnectionState.ready,
          messages: const [message],
          loadSenderRole: (_) async =>
              const TelegramChatMemberInfo(role: TelegramChatMemberRole.owner),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Owner'), findsOneWidget);
  });

  testWidgets('search result message ID is revealed in the conversation', (
    WidgetTester tester,
  ) async {
    const target = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 501),
      originalText: 'Search target',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    const other = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 502),
      originalText: 'Other message',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Search',
          connectionState: TelegramConnectionState.ready,
          messages: const [target, other],
          initialMessageId: 501,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Search target'), findsOneWidget);
  });

  testWidgets('unsupported Telegram content has fallback without AI action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'QA group',
          connectionState: TelegramConnectionState.ready,
          messages: [
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(500), messageId: 501),
              originalText: '',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              unsupportedContentType: 'messageSticker',
            ),
          ],
          onTranslateMessage: (_) {},
        ),
      ),
    );

    expect(
      find.text('This Telegram message cannot be displayed yet.'),
      findsOneWidget,
    );
    expect(find.text('Translate message'), findsNothing);
  });

  testWidgets('offers a download action for a Telegram photo', (
    WidgetTester tester,
  ) async {
    var requestedFileId = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Photo chat',
          connectionState: TelegramConnectionState.ready,
          messages: const [
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(500), messageId: 501),
              originalText: '',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              media: TelegramMediaAttachment(
                kind: TelegramMediaKind.photo,
                fileId: 502,
              ),
            ),
          ],
          onDownloadMedia: (media) => requestedFileId = media.fileId!,
        ),
      ),
    );

    await tester.tap(find.text('Download media'));
    expect(requestedFileId, 502);
  });

  testWidgets('offers attachment sending on a connected chat', (
    WidgetTester tester,
  ) async {
    var called = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Photo chat',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          onSendMedia: () => called++,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Attach media'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Photo or Video'));
    expect(called, 1);
  });

  testWidgets('anchors attachment menu directly above the composer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Attachment position',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          onSendMedia: () {},
        ),
      ),
    );

    final attach = find.byTooltip('Attach media');
    final attachBox = tester.renderObject<RenderBox>(attach);
    await tester.tap(attach);
    await tester.pumpAndSettle();

    final attachTop = attachBox.localToGlobal(Offset.zero).dy;
    final lastItem = tester.renderObject<RenderBox>(find.text('Wallet'));
    final menuBottom =
        lastItem.localToGlobal(Offset.zero).dy + lastItem.size.height;

    expect(menuBottom, lessThanOrEqualTo(attachTop + 2));
    expect(lastItem.size.width, lessThan(160));
  });

  testWidgets(
    'matches the Unigram attachment menu and keeps sticker beside composer',
    (WidgetTester tester) async {
      var stickerCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Attachment actions',
            connectionState: TelegramConnectionState.ready,
            messages: const [],
            onSendMedia: () {},
            onOpenStickerPicker: () => stickerCalls++,
            onSendContact: () {},
            onSendLocation: () {},
            onCreatePoll: () {},
          ),
        ),
      );

      await tester.tap(find.byTooltip('Attach media'));
      await tester.pumpAndSettle();
      for (final label in [
        'Photo or Video',
        'File',
        'Music',
        'Article',
        'Location',
        'Poll',
        'Checklist',
        'Contact',
        'Wallet',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Camera'), findsNothing);
      expect(find.byTooltip('Stickers and custom emoji'), findsOneWidget);
      expect(stickerCalls, 0);
    },
  );

  testWidgets('labels TDLib readiness as connection, not user presence', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatScreen(
          title: 'Alice',
          connectionState: TelegramConnectionState.ready,
          messages: [],
        ),
      ),
    );

    expect(find.text('Connected to Telegram'), findsNothing);
    expect(find.text('online'), findsNothing);
  });

  testWidgets('chat header opens the internal Telegram profile', (
    WidgetTester tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Alice Example',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          onOpenChatProfile: () => opened++,
        ),
      ),
    );

    expect(find.text('AE'), findsOneWidget);
    await tester.tap(find.text('Alice Example'));
    expect(opened, 1);
  });

  testWidgets('shows an honest disconnected Telegram state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SanovabaseApp());
    await tester.pumpAndSettle();
    expect(find.text('Telegram is not connected'), findsOneWidget);
    expect(find.text('Connect Telegram'), findsNothing);
  });

  testWidgets('switching every supported app language keeps Material labels', (
    WidgetTester tester,
  ) async {
    final language = ApplicationLanguageController(_WidgetLanguageStorage());
    await tester.pumpWidget(
      AnimatedBuilder(
        animation: language,
        builder: (context, _) => SanovabaseApp(applicationLanguage: language),
      ),
    );
    await tester.pumpAndSettle();

    for (final option in ApplicationLanguageController.languages) {
      await language.setLanguage(option.tag);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Material localization missing for ${option.tag}',
      );
      final scaffoldContext = tester.element(find.byType(Scaffold).first);
      expect(
        Localizations.of<MaterialLocalizations>(
          scaffoldContext,
          MaterialLocalizations,
        ),
        isNotNull,
        reason: 'MaterialLocalizations missing for ${option.tag}',
      );
    }
  });

  testWidgets(
    'ready connection waits safely for the TDLib account projection',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ChatListScreen(
            state: ChatListPresentationState(
              connectionState: TelegramConnectionState.ready,
            ),
          ),
        ),
      );

      expect(find.text('Loading Telegram chats…'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('connected account can start backend account linking', (
    WidgetTester tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: TelegramAccount(userId: 10, displayName: 'Sano User'),
          ),
          onConnectBackend: () => calls += 1,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Connect Sanovabase services'));

    expect(calls, 1);
  });

  testWidgets('Telegram menu follows the Unigram section order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: TelegramAccount(userId: 10, displayName: 'QA'),
          ),
          onOpenAccountSwitcher: () {},
          onAddAccount: () {},
          onOpenTelegramSettings: () {},
        ),
      ),
    );

    await tester.tap(find.byTooltip('Telegram menu'));
    await tester.pumpAndSettle();
    for (final label in [
      'Day Mode',
      'QA',
      'Add Account',
      'Contacts',
      'Calls',
      'Settings',
      'New Story',
      'New Group',
      'Saved Messages',
      'Money',
    ]) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets(
    'chat list shows TDLib cached preview, unread count and next page',
    (WidgetTester tester) async {
      var pageLoads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatListScreen(
            state: const ChatListPresentationState(
              connectionState: TelegramConnectionState.ready,
              account: TelegramAccount(userId: 10, displayName: 'QA'),
              hasMoreChats: true,
              threads: [
                ChatThreadPresentation(
                  summary: TelegramChatSummary(
                    chatId: ChatId(9),
                    title: 'Group',
                    lastActivityUnixMilliseconds: 1,
                    lastMessageId: 42,
                    lastMessageText: 'Cached Telegram message',
                    unreadCount: 3,
                  ),
                ),
              ],
            ),
            onLoadMoreChats: () => pageLoads++,
          ),
        ),
      );
      expect(find.text('Cached Telegram message'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('load-more-chats')));
      expect(pageLoads, 1);
    },
  );

  testWidgets('chat list requests the next page near the scroll end', (
    WidgetTester tester,
  ) async {
    var pageLoads = 0;
    final threads = List<ChatThreadPresentation>.generate(
      30,
      (index) => ChatThreadPresentation(
        summary: TelegramChatSummary(
          chatId: ChatId(index + 1),
          title: 'Chat $index',
          lastActivityUnixMilliseconds: index + 1,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: const TelegramAccount(userId: 10, displayName: 'QA'),
            hasMoreChats: true,
            threads: threads,
          ),
          onLoadMoreChats: () => pageLoads++,
        ),
      ),
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -2200));
    await tester.pump();

    expect(pageLoads, 1);
  });

  testWidgets('search results are grouped by Telegram source category', (
    WidgetTester tester,
  ) async {
    const account = TelegramAccount(userId: 10, displayName: 'QA');
    const results = [
      ChatThreadPresentation(
        summary: TelegramChatSummary(
          chatId: ChatId(1),
          title: 'Known chat',
          lastActivityUnixMilliseconds: 1,
        ),
        searchResultKind: ChatSearchResultKind.chats,
      ),
      ChatThreadPresentation(
        summary: TelegramChatSummary(
          chatId: ChatId(2),
          title: 'A contact',
          lastActivityUnixMilliseconds: 1,
        ),
        searchResultKind: ChatSearchResultKind.contacts,
      ),
      ChatThreadPresentation(
        summary: TelegramChatSummary(
          chatId: ChatId(3),
          title: 'Message match',
          lastActivityUnixMilliseconds: 1,
        ),
        searchResultKind: ChatSearchResultKind.messages,
        searchResultMessageId: 77,
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: account,
            searchResults: results,
          ),
          onSearchChats: (_) {},
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('chat-search-field')),
      'qa',
    );
    await tester.pump();
    expect(find.text('Chats'), findsAtLeastNWidgets(2));
    expect(find.text('Contacts'), findsOneWidget);
    expect(find.text('Messages'), findsNothing);
    expect(find.text('Known chat'), findsOneWidget);
    expect(find.text('A contact'), findsOneWidget);
    expect(find.text('Message match'), findsNothing);
  });

  testWidgets('search sender filter resolves a username before searching', (
    WidgetTester tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: TelegramAccount(userId: 10, displayName: 'QA'),
          ),
          onSearchChats: (_) {},
          onSearchSenderChanged: (query) async {
            selected = query;
            return query == null ? null : 9001;
          },
        ),
      ),
    );

    final searchField = find.byKey(const ValueKey<String>('chat-search-field'));
    await tester.tap(searchField);
    await tester.pump();
    final senderFilter = find.byIcon(Icons.person_search_outlined);
    await tester.drag(
      find.ancestor(
        of: senderFilter,
        matching: find.byType(SingleChildScrollView),
      ),
      const Offset(-500, 0),
    );
    await tester.tap(senderFilter);
    await tester.pumpAndSettle();
    final dialogField = find.byType(TextField).last;
    await tester.enterText(dialogField, '@sender');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(selected, '@sender');
  });

  testWidgets('chat search supports native focus and clear shortcuts', (
    WidgetTester tester,
  ) async {
    final searches = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: TelegramAccount(userId: 10, displayName: 'QA'),
          ),
          onSearchChats: searches.add,
        ),
      ),
    );

    final searchField = find.byKey(const ValueKey<String>('chat-search-field'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    final textField = tester.widget<TextField>(searchField);
    expect(textField.focusNode?.hasFocus, isTrue);

    await tester.enterText(searchField, 'old query');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(tester.widget<TextField>(searchField).controller?.text, isEmpty);
    expect(searches.last, isEmpty);
  });

  testWidgets('chat search offers invite-link joining for Telegram links', (
    WidgetTester tester,
  ) async {
    String? joined;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: TelegramAccount(userId: 10, displayName: 'QA'),
          ),
          onJoinInviteLink: (link) async => joined = link,
        ),
      ),
    );

    const searchKey = ValueKey<String>('chat-search-field');
    await tester.enterText(find.byKey(searchKey), 'https://t.me/+example');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('join-invite-link')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('join-invite-link')));
    await tester.pumpAndSettle();

    expect(joined, 'https://t.me/+example');
    expect(
      tester.widget<TextField>(find.byKey(searchKey)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('active translation exposes an explicit cancellation action', (
    WidgetTester tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Alice',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          operationInProgress: true,
          onCancelOperation: () => calls += 1,
        ),
      ),
    );

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    expect(calls, 1);
  });

  testWidgets(
    'renders TDLib projection and translation inside one message bubble',
    (WidgetTester tester) async {
      const identity = MessageIdentity(chatId: ChatId(42), messageId: 7001);
      const message = LocalMessageState(
        identity: identity,
        originalText: 'Good morning',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
        translationPhase: LocalTranslationPhase.translated,
        translatedText: 'Selamat pagi',
        translationRequestKey: 'request-7001',
      );
      const state = ChatListPresentationState(
        connectionState: TelegramConnectionState.ready,
        account: TelegramAccount(userId: 10, displayName: 'Sano User'),
        threads: [
          ChatThreadPresentation(
            summary: TelegramChatSummary(
              chatId: ChatId(42),
              title: 'Alice',
              lastActivityUnixMilliseconds: 1,
            ),
            messages: [message],
          ),
        ],
      );
      await tester.pumpWidget(
        const MaterialApp(home: ChatListScreen(state: state)),
      );

      expect(find.text('Sano User'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('AI inactive'), findsOneWidget);
      await tester.tap(find.text('Alice'));
      await tester.pumpAndSettle();

      final bubble = find.byKey(const ValueKey<MessageIdentity>(identity));
      expect(bubble, findsOneWidget);
      expect(
        find.descendant(of: bubble, matching: find.text('Good morning')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bubble, matching: find.text('Selamat pagi')),
        findsOneWidget,
      );
      expect(find.text('Good morning'), findsOneWidget);
      expect(find.text('Selamat pagi'), findsOneWidget);
    },
  );

  testWidgets('shows completed payment while entitlement waits for capacity', (
    WidgetTester tester,
  ) async {
    final state = ChatListPresentationState(
      connectionState: TelegramConnectionState.ready,
      account: const TelegramAccount(userId: 10, displayName: 'Sano User'),
      subscription: SubscriptionOverview(
        active: null,
        queued: const [],
        paidWaitingCapacity: [
          PaidWaitingCapacitySnapshot(
            planCode: 'sanovabase_30d',
            paidAt: DateTime.utc(2026, 11, 30),
            waitingPosition: 1,
          ),
        ],
        queueCapacity: 3,
      ),
      threads: const [],
    );

    await tester.pumpWidget(MaterialApp(home: ChatListScreen(state: state)));

    expect(
      find.text('Payment complete • waiting for capacity'),
      findsOneWidget,
    );
    expect(find.text('AI inactive'), findsNothing);
  });

  testWidgets('connected account exposes confirmed unlink from the app bar', (
    WidgetTester tester,
  ) async {
    final unlink = WidgetUnlink();
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: const ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: TelegramAccount(userId: 10, displayName: 'Sano User'),
          ),
          accountUnlink: unlink,
          onUnlinked: () => completed = true,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Disconnect account'));
    await tester.pumpAndSettle();
    expect(
      find.text('Disconnect this account from this device?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Sign out and clear this device'));
    await tester.pumpAndSettle();

    expect(unlink.calls, 1);
    expect(completed, isTrue);
    expect(
      find.text('Disconnect this account from this device?'),
      findsNothing,
    );
  });

  testWidgets('connected account can open retained payment history', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: const TelegramAccount(
              userId: 10,
              displayName: 'Sano User',
            ),
            paymentHistory: PaymentHistory(
              serverTime: DateTime.utc(2026, 11, 30),
              invoiceValiditySeconds: 1800,
              invoices: const [],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Invoices and payments'));
    await tester.pumpAndSettle();

    expect(find.text('Invoices and payments'), findsOneWidget);
    expect(find.text('No invoices yet.'), findsOneWidget);
  });

  testWidgets(
    'offline chat remains visible while every send control is disabled',
    (WidgetTester tester) async {
      var sendCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Offline chat',
            connectionState: TelegramConnectionState.offline,
            messages: const [],
            onSendText: (_) => sendCalls += 1,
            onTranslateDraft: (_) => sendCalls += 1,
            onStartVoiceTranslation: () => sendCalls += 1,
          ),
        ),
      );

      expect(find.text('Telegram offline'), findsOneWidget);
      expect(
        find.text('Messages from this chat will appear here.'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
      expect(find.byIcon(Icons.translate), findsNothing);
      expect(sendCalls, 0);
    },
  );

  testWidgets(
    'voice translation follows text permission, not voice-note rights',
    (WidgetTester tester) async {
      var started = false;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Writable channel',
            chatKind: TelegramChatKind.channel,
            connectionState: TelegramConnectionState.ready,
            messages: const [],
            canSendText: true,
            onStartVoiceTranslation: () => started = true,
          ),
        ),
      );

      await tester.longPress(
        find.byTooltip('Voice message · Voice translation'),
      );
      expect(started, isTrue);
    },
  );

  testWidgets(
    'voice translation affordance is absent when the callback is unavailable',
    (WidgetTester tester) async {
      var started = false;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Secret chat',
            chatKind: TelegramChatKind.secretChat,
            connectionState: TelegramConnectionState.ready,
            messages: const [],
            canSendText: true,
            onStartVoiceTranslation: null,
          ),
        ),
      );

      expect(find.byTooltip('Voice message · Voice translation'), findsNothing);
      expect(find.byTooltip('Voice message'), findsOneWidget);

      await tester.longPress(find.byTooltip('Voice message'));
      expect(started, isFalse);
    },
  );

  testWidgets('tap records a normal voice message in writable chat', (
    WidgetTester tester,
  ) async {
    var voiceNoteCalls = 0;
    var voiceTranslationCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'QA chat',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          canSendVoiceNote: true,
          onSendVoiceNote: () => voiceNoteCalls++,
          onStartVoiceTranslation: () => voiceTranslationCalls++,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Voice message · Voice translation'));

    expect(voiceNoteCalls, 1);
    expect(voiceTranslationCalls, 0);
  });

  testWidgets('renders a photo attachment from Telegram history', (
    WidgetTester tester,
  ) async {
    final message = LocalMessageState(
      identity: const MessageIdentity(chatId: ChatId(55), messageId: 701),
      originalText: 'QA photo caption',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.synchronized,
      media: const TelegramMediaAttachment(
        kind: TelegramMediaKind.photo,
        fileId: 701,
        fileSize: 4096,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'QA group',
          connectionState: TelegramConnectionState.ready,
          messages: [message],
        ),
      ),
    );

    expect(find.text('Download media'), findsOneWidget);
    expect(find.text('Photo'), findsNothing);
    expect(find.text('QA photo caption'), findsOneWidget);
  });

  testWidgets('renders Telegram contacts and locations as message cards', (
    WidgetTester tester,
  ) async {
    var openedLocations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Shared items',
          connectionState: TelegramConnectionState.ready,
          onOpenLocation: (_) => openedLocations++,
          messages: const [
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(500), messageId: 601),
              originalText: 'Ada Lovelace',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              messageThreadId: 42,
              media: TelegramMediaAttachment(
                kind: TelegramMediaKind.contact,
                contactName: 'Ada Lovelace',
                contactPhoneNumber: '+628123456789',
              ),
            ),
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(500), messageId: 602),
              originalText: '',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              media: TelegramMediaAttachment(
                kind: TelegramMediaKind.location,
                latitude: -6.2,
                longitude: 106.8,
              ),
            ),
          ],
        ),
      ),
    );

    expect(find.text('Ada Lovelace'), findsWidgets);
    expect(find.text('Topic #42'), findsOneWidget);
    expect(find.text('+628123456789'), findsOneWidget);
    expect(find.text('-6.20000, 106.80000'), findsOneWidget);
    await tester.tap(find.text('-6.20000, 106.80000'));
    expect(openedLocations, 1);
  });

  testWidgets('history loading and failure are distinct from an empty chat', (
    WidgetTester tester,
  ) async {
    var retryCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'History QA',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          historyState: const ChatHistoryState.loading(),
          onRetryHistory: () => retryCalls++,
        ),
      ),
    );
    expect(find.text('Loading chat history…'), findsOneWidget);
    expect(
      find.text('Messages from this chat will appear here.'),
      findsNothing,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'History QA',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          historyState: const ChatHistoryState.failed(),
          onRetryHistory: () => retryCalls++,
        ),
      ),
    );
    expect(find.text('Could not load chat history.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retryCalls, 1);
  });

  testWidgets(
    'empty private chat shows and sends the Telegram greeting sticker',
    (WidgetTester tester) async {
      var greetingSends = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Greeting QA',
            connectionState: TelegramConnectionState.ready,
            messages: const [],
            emptyGreetingSticker: const TelegramSticker(
              id: 1,
              setId: 2,
              emoji: '👋',
              width: 512,
              height: 512,
              fileId: 42,
            ),
            onSendGreetingSticker: () => greetingSends++,
          ),
        ),
      );

      expect(
        find.text('Messages from this chat will appear here.'),
        findsOneWidget,
      );
      expect(find.text('👋'), findsOneWidget);
      await tester.tap(find.text('👋'));
      expect(greetingSends, 1);
    },
  );

  testWidgets('renders invoice and paid media message cards', (
    WidgetTester tester,
  ) async {
    var payCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Commerce QA',
          connectionState: TelegramConnectionState.ready,
          onPayInvoice: (_) => payCalls++,
          messages: const [
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(700), messageId: 1),
              originalText: 'Premium item\nOne month\n500 USD',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              media: TelegramMediaAttachment(
                kind: TelegramMediaKind.document,
                invoiceTitle: 'Premium item',
                invoiceDescription: 'One month',
                invoiceCurrency: 'USD',
                invoiceTotalAmount: 500,
              ),
            ),
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(700), messageId: 2),
              originalText: 'Paid media · 2 item(s)',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              media: TelegramMediaAttachment(
                kind: TelegramMediaKind.document,
                paidMediaCount: 2,
              ),
            ),
          ],
        ),
      ),
    );

    expect(find.text('Premium item'), findsWidgets);
    expect(find.text('One month'), findsOneWidget);
    expect(find.text('5.0 USD'), findsOneWidget);
    expect(find.text('Paid media · 2 item(s)'), findsWidgets);
    await tester.tap(find.text('Pay'));
    expect(payCalls, 1);
  });

  testWidgets('renders Telegram service messages as centered service bubbles', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Service QA',
          connectionState: TelegramConnectionState.ready,
          messages: const [
            LocalMessageState(
              identity: MessageIdentity(chatId: ChatId(701), messageId: 1),
              originalText: '',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
              serviceMessage: TelegramServiceMessage(
                kind: TelegramServiceMessageKind.screenshotTaken,
                isCurrentUser: false,
                text: 'A screenshot was taken',
              ),
            ),
          ],
        ),
      ),
    );

    await tester.pump();
    expect(find.text('A screenshot was taken'), findsOneWidget);
  });

  testWidgets('exposes the forum topics action from a chat header', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Forum QA',
          chatKind: TelegramChatKind.supergroup,
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          onOpenForumTopics: () {},
          onOpenScheduledMessages: () {},
        ),
      ),
    );

    expect(find.byTooltip('Forum topics'), findsOneWidget);
    expect(find.byTooltip('Scheduled messages'), findsOneWidget);
  });

  testWidgets('collapses secondary header actions into compact overflow', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(400, 800)),
          child: ChatScreen(
            title: 'Compact chat',
            connectionState: TelegramConnectionState.ready,
            messages: const [],
            onOpenSettings: () {},
            onOpenNativeFeatures: () {},
            onOpenForumTopics: () {},
            onOpenScheduledMessages: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expect(find.byTooltip('Forum topics'), findsNothing);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text('Forum topics'), findsOneWidget);
    expect(find.text('Telegram features'), findsNothing);
  });

  testWidgets('older message pagination control is not shown', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'History QA',
          connectionState: TelegramConnectionState.ready,
          messages: [
            LocalMessageState(
              identity: const MessageIdentity(chatId: ChatId(55), messageId: 1),
              originalText: 'latest cached message',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
            ),
          ],
          historyState: const ChatHistoryState(phase: ChatHistoryPhase.loaded),
        ),
      ),
    );

    expect(find.text('Load older messages'), findsNothing);
  });

  testWidgets('opens archived chats from a separate archive folder', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: const TelegramAccount(userId: 1, displayName: 'QA'),
            threads: const [
              ChatThreadPresentation(
                summary: TelegramChatSummary(
                  chatId: ChatId(99),
                  title: 'Archived QA group',
                  lastActivityUnixMilliseconds: 1,
                  kind: TelegramChatKind.basicGroup,
                  isArchived: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Archived Chats'), findsOneWidget);
    expect(find.text('Archived QA group'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('archive-folder-row')));
    await tester.pumpAndSettle();

    expect(find.text('Archived Chats'), findsOneWidget);
    expect(find.text('Archived QA group'), findsOneWidget);
    expect(find.text('Archived • Group'), findsNothing);
  });

  testWidgets('desktop uses a chat list and active conversation side by side', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: ChatListScreen(
          state: ChatListPresentationState(
            connectionState: TelegramConnectionState.ready,
            account: const TelegramAccount(userId: 1, displayName: 'QA'),
            threads: const [
              ChatThreadPresentation(
                summary: TelegramChatSummary(
                  chatId: ChatId(100),
                  title: 'Active QA group',
                  lastActivityUnixMilliseconds: 2,
                  kind: TelegramChatKind.supergroup,
                ),
                messages: [
                  LocalMessageState(
                    identity: MessageIdentity(
                      chatId: ChatId(100),
                      messageId: 4,
                    ),
                    originalText: 'A visible recent message',
                    isOutgoing: false,
                    delivery: TelegramUpdateDelivery.synchronized,
                  ),
                ],
              ),
              ChatThreadPresentation(
                summary: TelegramChatSummary(
                  chatId: ChatId(101),
                  title: 'Archived QA channel',
                  lastActivityUnixMilliseconds: 1,
                  kind: TelegramChatKind.channel,
                  isArchived: true,
                ),
              ),
            ],
          ),
          chatBuilder: (_, thread) =>
              Center(child: Text('Open: ${thread.summary.title}')),
        ),
      ),
    );

    expect(find.text('Active QA group'), findsOneWidget);
    expect(find.text('A visible recent message'), findsOneWidget);
    expect(find.text('Open: Active QA group'), findsOneWidget);
    expect(find.text('Archived QA channel'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('archive-folder-row')));
    await tester.pumpAndSettle();
    expect(find.text('Archived QA channel'), findsOneWidget);
    expect(find.text('Active QA group'), findsNothing);
    expect(find.text('Open: Active QA group'), findsOneWidget);

    await tester.tap(find.text('Archived QA channel'));
    await tester.pumpAndSettle();
    expect(find.text('Open: Archived QA channel'), findsOneWidget);
  });

  testWidgets('online composer routes source text to one selected action', (
    WidgetTester tester,
  ) async {
    final sent = <String>[];
    final translated = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Alice',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          onSendText: sent.add,
          onTranslateDraft: translated.add,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Private draft');
    await tester.pump();
    await tester.tap(find.byTooltip('Translate'));
    await tester.pump();

    expect(translated, ['Private draft']);
    expect(sent, isEmpty);

    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    expect(sent, ['Private draft']);
    expect(translated, hasLength(1));
  });

  testWidgets(
    'message actions support reply command, copy, edit, forward, and delete',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const incoming = LocalMessageState(
        identity: MessageIdentity(chatId: ChatId(42), messageId: 1),
        originalText: 'Incoming text',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      );
      const outgoing = LocalMessageState(
        identity: MessageIdentity(chatId: ChatId(42), messageId: 2),
        originalText: 'Outgoing text',
        isOutgoing: true,
        delivery: TelegramUpdateDelivery.live,
      );
      final replies = <(String, int)>[];
      final translated = <int>[];
      final edited = <int>[];
      final forwarded = <int>[];
      final deleted = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Actions',
            connectionState: TelegramConnectionState.ready,
            messages: const [incoming, outgoing],
            onSendText: (_) {},
            onReplyText: (text, message) =>
                replies.add((text, message.identity.messageId)),
            onTranslateMessage: (message) =>
                translated.add(message.identity.messageId),
            onEditMessage: (message) => edited.add(message.identity.messageId),
            onForwardMessage: (message) =>
                forwarded.add(message.identity.messageId),
            onDeleteMessage: (message) =>
                deleted.add(message.identity.messageId),
          ),
        ),
      );

      Finder messageBubble(LocalMessageState message) =>
          find.byKey(ValueKey<MessageIdentity>(message.identity));

      Future<void> openActions(LocalMessageState message) async {
        final gesture = tester.widget<GestureDetector>(
          find
              .descendant(
                of: messageBubble(message),
                matching: find.byType(GestureDetector),
              )
              .first,
        );
        gesture.onLongPress!();
        await tester.pumpAndSettle();
      }

      await openActions(incoming);
      expect(find.text('Reply'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Translate'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '/translate');
      await tester.pump();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pump();
      expect(translated, [1]);
      expect(replies, isEmpty);

      await tester.ensureVisible(messageBubble(incoming));
      await openActions(incoming);
      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(find.text('Copy'), findsWidgets);
      await tester.pump(const Duration(seconds: 3));

      await tester.ensureVisible(messageBubble(outgoing));
      await openActions(outgoing);
      expect(find.text('Edit'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(edited, [2]);

      await tester.ensureVisible(messageBubble(outgoing));
      await openActions(outgoing);
      await tester.tap(find.text('Forward'));
      await tester.pumpAndSettle();
      expect(forwarded, [2]);

      await tester.ensureVisible(messageBubble(outgoing));
      await openActions(outgoing);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, [2]);
      expect(find.byIcon(Icons.check), findsOneWidget);
    },
  );

  testWidgets(
    'message bubble hides inline translate but keeps it in the action menu',
    (WidgetTester tester) async {
      const message = LocalMessageState(
        identity: MessageIdentity(chatId: ChatId(42), messageId: 3),
        originalText: 'Incoming text',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            title: 'Translate action placement',
            connectionState: TelegramConnectionState.ready,
            messages: const [message],
            onTranslateMessage: (_) {},
          ),
        ),
      );

      expect(find.widgetWithText(TextButton, 'Translate'), findsNothing);

      final gesture = tester.widget<GestureDetector>(
        find
            .descendant(
              of: find.byKey(ValueKey<MessageIdentity>(message.identity)),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      gesture.onLongPress!();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Translate'), findsOneWidget);
    },
  );

  testWidgets('Select Message supports multi-select and exits cleanly', (
    WidgetTester tester,
  ) async {
    const first = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 31),
      originalText: 'First message',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    const second = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 32),
      originalText: 'Second message',
      isOutgoing: true,
      delivery: TelegramUpdateDelivery.live,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Selection',
          connectionState: TelegramConnectionState.ready,
          messages: const [first, second],
        ),
      ),
    );

    final firstActions = tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byKey(ValueKey<MessageIdentity>(first.identity)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    firstActions.onLongPress!();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select message'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.ensureVisible(
      find.byKey(ValueKey<MessageIdentity>(second.identity)),
    );
    final secondGesture = tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byKey(ValueKey<MessageIdentity>(second.identity)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    secondGesture.onTap!();
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(ValueKey<MessageIdentity>(first.identity)),
        matching: find.byType(TelegramFormattedText),
      ),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('message menu offers only TDLib-permitted actions', (
    WidgetTester tester,
  ) async {
    const message = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 8),
      originalText: 'Protected message',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Group',
          connectionState: TelegramConnectionState.ready,
          messages: const [message],
          onReplyText: (_, _) {},
          onTranslateMessage: (_) {},
          onEditMessage: (_) {},
          onForwardMessage: (_) {},
          onDeleteMessage: (_) {},
          loadMessageCapabilities: (_) async =>
              const TelegramMessageCapabilities(
                canReply: true,
                canCopy: false,
                canEdit: false,
                canForward: false,
                canDeleteForSelf: true,
                canDeleteForEveryone: false,
              ),
        ),
      ),
    );
    await tester.ensureVisible(
      find.byKey(ValueKey<MessageIdentity>(message.identity)),
    );
    final messageGesture = tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byKey(ValueKey<MessageIdentity>(message.identity)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    messageGesture.onSecondaryTapDown!(
      TapDownDetails(
        globalPosition: tester.getCenter(
          find.byKey(ValueKey<MessageIdentity>(message.identity)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Copy'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Translate'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Forward'), findsNothing);
    await tester.tap(find.text('Select message'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byTooltip('Copy selected messages'), findsNothing);
    await tester.tap(find.byTooltip('Cancel selection'));
    await tester.pumpAndSettle();
  });

  testWidgets('selection toolbar can delete selected messages in bulk', (
    WidgetTester tester,
  ) async {
    const first = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 41),
      originalText: 'First',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    const second = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 42),
      originalText: 'Second',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    List<int>? deleted;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Bulk delete',
          connectionState: TelegramConnectionState.ready,
          messages: const [first, second],
          onDeleteSelectedMessages: (messages) async {
            deleted = messages
                .map((message) => message.identity.messageId)
                .toList();
          },
        ),
      ),
    );
    final firstGesture = tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byKey(ValueKey<MessageIdentity>(first.identity)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    firstGesture.onLongPress!();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select message'));
    await tester.pumpAndSettle();
    final secondGesture = tester.widget<GestureDetector>(
      find
          .descendant(
            of: find.byKey(ValueKey<MessageIdentity>(second.identity)),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    secondGesture.onTap!();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected messages'));
    await tester.pumpAndSettle();
    expect(find.text('Delete selected messages?'), findsOneWidget);
    await tester.tap(find.text('Delete selected messages').last);
    await tester.pumpAndSettle();
    expect(deleted, [41, 42]);
  });

  testWidgets('message menu exposes pin only when TDLib permits it', (
    WidgetTester tester,
  ) async {
    const message = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 9),
      originalText: 'Pin me',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    var capabilitiesLoaded = false;
    bool? requestedPinned;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Chat',
          connectionState: TelegramConnectionState.ready,
          messages: const [message],
          onPinMessage: (_, pinned) async => requestedPinned = pinned,
          loadMessageCapabilities: (_) async {
            capabilitiesLoaded = true;
            return const TelegramMessageCapabilities(
              canReply: false,
              canCopy: true,
              canEdit: false,
              canForward: false,
              canDeleteForSelf: false,
              canDeleteForEveryone: false,
              canPin: true,
            );
          },
        ),
      ),
    );
    final bubbleGesture = find.descendant(
      of: find.byKey(ValueKey<MessageIdentity>(message.identity)),
      matching: find.byType(GestureDetector),
    );
    expect(bubbleGesture, findsOneWidget);
    tester.widget<GestureDetector>(bubbleGesture.first).onLongPress!();
    await tester.pumpAndSettle();
    expect(capabilitiesLoaded, isTrue);
    expect(find.text('Pin message'), findsOneWidget);
    await tester.tap(find.text('Pin message'));
    expect(requestedPinned, isTrue);
  });

  testWidgets('pinned message is surfaced in a tappable conversation banner', (
    WidgetTester tester,
  ) async {
    const message = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 10),
      originalText: 'Important announcement',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
      isPinned: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Chat',
          connectionState: TelegramConnectionState.ready,
          messages: const [message],
        ),
      ),
    );
    expect(find.text('Important announcement'), findsNWidgets(2));
    await tester.tap(find.text('Important announcement').first);
    await tester.pumpAndSettle();
  });

  testWidgets('reply metadata renders a compact preview in the bubble', (
    WidgetTester tester,
  ) async {
    const target = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 10),
      originalText: 'Original message',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
    );
    const reply = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 11),
      originalText: 'My reply',
      isOutgoing: true,
      delivery: TelegramUpdateDelivery.live,
      replyToMessageId: 10,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Chat',
          connectionState: TelegramConnectionState.ready,
          messages: const [target, reply],
        ),
      ),
    );
    expect(find.text('Original message'), findsNWidgets(2));
    expect(find.text('My reply'), findsOneWidget);
  });

  testWidgets('renders a Telegram poll and sends selected option positions', (
    WidgetTester tester,
  ) async {
    const poll = TelegramPoll(
      id: 99,
      question: 'Which client should ship first?',
      options: [
        TelegramPollOption(
          id: 'option-a',
          text: 'Windows',
          voterCount: 3,
          votePercentage: 75,
          isChosen: false,
          isBeingChosen: false,
        ),
        TelegramPollOption(
          id: 'option-b',
          text: 'Android',
          voterCount: 1,
          votePercentage: 25,
          isChosen: false,
          isBeingChosen: false,
        ),
      ],
      totalVoterCount: 4,
      isAnonymous: true,
      allowsMultipleAnswers: false,
      allowsRevoting: true,
      canSeeResults: true,
      isClosed: false,
    );
    const message = LocalMessageState(
      identity: MessageIdentity(chatId: ChatId(42), messageId: 99),
      originalText: '',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.live,
      poll: poll,
    );
    List<int>? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Polls',
          connectionState: TelegramConnectionState.ready,
          messages: const [message],
          onVotePoll: (_, optionIds) async => selected = optionIds,
        ),
      ),
    );
    expect(find.text('Which client should ship first?'), findsOneWidget);
    expect(find.text('Windows'), findsOneWidget);
    await tester.tap(find.text('Android'));
    expect(selected, [1]);
  });

  testWidgets('shows the Unigram-style schedule action from send long press', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          title: 'Schedule',
          connectionState: TelegramConnectionState.ready,
          messages: const [],
          onSendText: (_) {},
          onScheduleText: (_, _) async {},
          onSendWhenOnlineText: (_) async {},
          onSendSilentlyText: (_) async {},
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'send later');
    await tester.pump();
    await tester.longPress(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    expect(find.text('Schedule message'), findsOneWidget);
    expect(find.text('Send when online'), findsOneWidget);
    expect(find.text('Send without sound'), findsOneWidget);
    await tester.tap(find.text('Send without sound'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });
}
