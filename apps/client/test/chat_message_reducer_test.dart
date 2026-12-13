import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

void main() {
  test('updates pinned state without replacing message content', () {
    final reducer = ChatMessageReducer();
    const identity = MessageIdentity(chatId: ChatId(55), messageId: 10);
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 10,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      ),
    );
    expect(
      reducer.applyPinned(
        const TelegramMessagePinnedUpdate(
          chatId: ChatId(55),
          messageId: 10,
          isPinned: true,
        ),
      ),
      isTrue,
    );
    expect(reducer.message(identity)?.originalText, 'hello');
    expect(reducer.message(identity)?.isPinned, isTrue);
  });

  test('updates message reactions without replacing message content', () {
    final reducer = ChatMessageReducer();
    const identity = MessageIdentity(chatId: ChatId(55), messageId: 10);
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 10,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      ),
    );
    expect(
      reducer.applyReactions(
        const TelegramMessageReactionsUpdate(
          chatId: ChatId(55),
          messageId: 10,
          reactions: [
            TelegramMessageReaction(
              kind: TelegramMessageReactionKind.emoji,
              value: '👍',
              totalCount: 2,
              isChosen: true,
            ),
          ],
        ),
      ),
      isTrue,
    );
    expect(reducer.message(identity)?.originalText, 'hello');
    expect(reducer.message(identity)?.reactions.single.value, '👍');
    expect(reducer.message(identity)?.reactions.single.isChosen, isTrue);
  });

  test('keeps text entities in the message projection and edit update', () {
    final reducer = ChatMessageReducer();
    const identity = MessageIdentity(chatId: ChatId(55), messageId: 10);
    const bold = TelegramTextEntity(
      offset: 0,
      length: 5,
      kind: TelegramTextEntityKind.bold,
      typeName: 'textEntityTypeBold',
    );
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 10,
        text: 'hello',
        entities: [bold],
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
      ),
    );
    expect(reducer.message(identity)?.entities, [bold]);

    const italic = TelegramTextEntity(
      offset: 0,
      length: 5,
      kind: TelegramTextEntityKind.italic,
      typeName: 'textEntityTypeItalic',
    );
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 10,
        text: 'hello',
        entities: [italic],
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      ),
    );
    expect(reducer.message(identity)?.entities, [italic]);
  });

  test('sender name resolution updates one group message in place', () {
    final reducer = ChatMessageReducer();
    const identity = MessageIdentity(chatId: ChatId(55), messageId: 90);
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 90,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
        sender: TelegramMessageSender(kind: TelegramSenderKind.user, id: 9001),
      ),
    );
    final changed = reducer.resolveSenderName(
      const TelegramSenderNameUpdate(
        kind: TelegramSenderKind.user,
        id: 9001,
        displayName: 'QA Sender',
      ),
    );
    expect(changed, {const ChatId(55)});
    expect(reducer.messagesFor(const ChatId(55)), hasLength(1));
    expect(reducer.message(identity)?.sender?.displayName, 'QA Sender');

    reducer.replace(
      reducer
          .message(identity)!
          .copyWith(
            translationPhase: LocalTranslationPhase.translated,
            translatedText: 'translated',
          ),
    );
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 90,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
        sender: TelegramMessageSender(
          kind: TelegramSenderKind.user,
          id: 9001,
          displayName: 'Renamed Sender',
        ),
      ),
    );
    expect(reducer.message(identity)?.sender?.displayName, 'Renamed Sender');
    expect(reducer.message(identity)?.translatedText, 'translated');
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 90,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      ),
    );
    expect(reducer.message(identity)?.sender?.displayName, 'Renamed Sender');
    expect(reducer.message(identity)?.translatedText, 'translated');
  });

  test(
    'unknown content survives history and edit without duplicate identity',
    () {
      final reducer = ChatMessageReducer();
      const identity = MessageIdentity(chatId: ChatId(55), messageId: 90);
      const unknown = TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 90,
        text: '',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
        unsupportedContentType: 'messageSticker',
      );
      expect(reducer.applyHistory(unknown), isTrue);
      expect(
        reducer.message(identity)?.unsupportedContentType,
        'messageSticker',
      );

      reducer.apply(
        const TelegramMessageUpdate(
          chatId: ChatId(55),
          messageId: 90,
          text: 'edited text',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.live,
        ),
      );
      expect(reducer.messagesFor(const ChatId(55)), hasLength(1));
      expect(reducer.message(identity)?.originalText, 'edited text');
      expect(reducer.message(identity)?.unsupportedContentType, isNull);
    },
  );

  test('TDLib file updates complete a message media local path', () {
    final reducer = ChatMessageReducer();
    const identity = MessageIdentity(chatId: ChatId(55), messageId: 90);
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 90,
        text: '',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
        media: TelegramMediaAttachment(
          kind: TelegramMediaKind.photo,
          fileId: 910,
        ),
      ),
    );

    reducer.applyLocalFileUpdate(
      const TelegramLocalFileUpdate(
        fileId: 910,
        localPath: r'C:\tdlib\files\photo.jpg',
        isDownloadingCompleted: true,
        isDownloadingActive: false,
      ),
    );

    expect(
      reducer.message(identity)?.media?.localPath,
      r'C:\tdlib\files\photo.jpg',
    );
  });

  test(
    'incomplete file updates show progress without exposing a partial path',
    () {
      final reducer = ChatMessageReducer();
      const identity = MessageIdentity(chatId: ChatId(55), messageId: 90);
      reducer.apply(
        const TelegramMessageUpdate(
          chatId: ChatId(55),
          messageId: 90,
          text: '',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.photo,
            fileId: 910,
          ),
        ),
      );

      reducer.applyLocalFileUpdate(
        const TelegramLocalFileUpdate(
          fileId: 910,
          localPath: r'C:\tdlib\files\partial.jpg',
          isDownloadingCompleted: false,
          isDownloadingActive: true,
        ),
      );

      expect(reducer.message(identity)?.media?.localPath, isNull);
      expect(reducer.message(identity)?.media?.isDownloading, isTrue);
    },
  );

  test('incoming read update marks only messages covered by TDLib cursor', () {
    final reducer = ChatMessageReducer();
    for (final entry in [
      (id: 10, outgoing: false),
      (id: 11, outgoing: false),
      (id: 12, outgoing: true),
    ]) {
      reducer.apply(
        TelegramMessageUpdate(
          chatId: const ChatId(55),
          messageId: entry.id,
          text: 'message',
          isOutgoing: entry.outgoing,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
      );
    }
    reducer.markIncomingRead(
      const TelegramIncomingReadUpdate(
        chatId: ChatId(55),
        lastReadInboxMessageId: 10,
        unreadCount: 0,
      ),
    );
    expect(
      reducer
          .message(const MessageIdentity(chatId: ChatId(55), messageId: 10))
          ?.status,
      TelegramMessageStatus.read,
    );
    expect(
      reducer
          .message(const MessageIdentity(chatId: ChatId(55), messageId: 11))
          ?.status,
      TelegramMessageStatus.sent,
    );
    expect(
      reducer
          .message(const MessageIdentity(chatId: ChatId(55), messageId: 12))
          ?.status,
      TelegramMessageStatus.sent,
    );
  });
}
