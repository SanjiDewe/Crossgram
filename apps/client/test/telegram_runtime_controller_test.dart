import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_history_state.dart';
import 'package:sanovabase_client/src/features/chat/application/telegram_runtime_controller.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_api.dart';
import 'package:sanovabase_client/src/features/translation/application/incoming_translation_controller.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_api_port.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_history_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_list_pagination_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_message_view_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class FailingStartTelegramClient implements TelegramClientPort {
  final updatesController = StreamController<TelegramUpdate>.broadcast();
  int startCalls = 0;
  bool failStart = true;

  @override
  Stream<TelegramUpdate> get updates => updatesController.stream;

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {
    startCalls++;
    if (failStart) {
      throw StateError('test start failure');
    }
  }

  @override
  Future<TelegramAccount> getMe() async =>
      const TelegramAccount(userId: 1, displayName: 'Test');

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async =>
      const [];

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
  }) async => TelegramSendReceipt(
    chatId: chatId,
    messageId: 1,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) async => const TelegramSendReconciliation.unknown();

  @override
  Future<void> close() => updatesController.close();

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async =>
      const LocalTelegramDeletionResult(
        databaseDeleted: true,
        encryptionKeyDeleted: true,
        cacheDeleted: true,
      );
}

final class RuntimeTelegramClient
    implements
        TelegramClientPort,
        TelegramChatHistoryPort,
        TelegramChatListPaginationPort,
        TelegramMessageViewPort {
  final updatesController = StreamController<TelegramUpdate>.broadcast();
  List<TelegramChatSummary> summaries = const [
    TelegramChatSummary(
      chatId: ChatId(9),
      title: 'Chat',
      lastActivityUnixMilliseconds: 1,
    ),
  ];
  @override
  bool hasMoreChats = false;
  int historyCalls = 0;
  final historyCursors = <int>[];
  final historyDirections = <TelegramChatHistoryDirection>[];
  final viewedMessageIds = <int>[];
  List<TelegramMessageUpdate> history = const [];
  Object? historyFailure;
  Completer<List<TelegramMessageUpdate>>? nextHistoryResponse;
  int destroyCalls = 0;

  @override
  Stream<TelegramUpdate> get updates => updatesController.stream;

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {}

  @override
  Future<TelegramAccount> getMe() async =>
      const TelegramAccount(userId: 7, displayName: 'Runtime User');

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async =>
      summaries;

  @override
  Future<List<TelegramMessageUpdate>> loadHistory({
    required ChatId chatId,
    required int limit,
    int fromMessageId = 0,
    TelegramChatHistoryDirection direction =
        TelegramChatHistoryDirection.backward,
  }) async {
    historyCalls += 1;
    historyCursors.add(fromMessageId);
    historyDirections.add(direction);
    final pending = nextHistoryResponse;
    if (pending != null) {
      nextHistoryResponse = null;
      return pending.future;
    }
    if (historyFailure != null) throw historyFailure!;
    final candidates =
        history
            .where((message) => message.chatId == chatId)
            .where((message) {
              if (fromMessageId == 0) return true;
              return direction == TelegramChatHistoryDirection.backward
                  ? message.messageId < fromMessageId
                  : message.messageId > fromMessageId;
            })
            .toList(growable: false)
          ..sort((left, right) => right.messageId.compareTo(left.messageId));
    return candidates.take(limit).toList().reversed.toList(growable: false);
  }

  @override
  Future<void> viewMessages({
    required ChatId chatId,
    required List<int> messageIds,
  }) async {
    viewedMessageIds.addAll(messageIds);
  }

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
  }) async => TelegramSendReceipt(
    chatId: chatId,
    messageId: 1,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) async => const TelegramSendReconciliation.unknown();

  @override
  Future<void> close() => updatesController.close();

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async {
    destroyCalls++;
    return const LocalTelegramDeletionResult(
      databaseDeleted: true,
      encryptionKeyDeleted: true,
      cacheDeleted: true,
    );
  }
}

final class NoopTranslationApi implements TranslationApiPort {
  int translateCalls = 0;
  @override
  Future<void> cancel({required String requestKey}) async {}

  @override
  Future<TranslationApiResult> translate({
    required String requestKey,
    required ChatId chatId,
    required String sourceText,
    required String targetLanguage,
  }) async {
    translateCalls++;
    return TranslationApiResult(
      requestKey: requestKey,
      translatedText: sourceText,
      sourceCharacters: sourceText.length,
    );
  }
}

final class DelayedTranslationApi implements TranslationApiPort {
  final result = Completer<TranslationApiResult>();
  int cancelCalls = 0;

  @override
  Future<void> cancel({required String requestKey}) async {
    cancelCalls += 1;
  }

  @override
  Future<TranslationApiResult> translate({
    required String requestKey,
    required ChatId chatId,
    required String sourceText,
    required String targetLanguage,
  }) => result.future;
}

TelegramClientConfiguration configuration() => TelegramClientConfiguration(
  apiId: 1,
  apiHash: 'hash',
  databaseDirectory: 'database',
  filesDirectory: 'files',
  databaseEncryptionKey: const [],
  systemLanguageCode: 'en',
  deviceModel: 'test',
  systemVersion: 'test',
  applicationVersion: 'test',
);

TelegramRuntimeController subject(FailingStartTelegramClient client) {
  final preferences = TranslationPreferences(
    defaultTargetLanguage: 'Indonesian',
  );
  final messages = ChatMessageReducer();
  final incoming = IncomingTranslationController(
    preferences: preferences,
    translationApi: NoopTranslationApi(),
    messages: messages,
    requestKeyFactory: () => 'test-request',
  );
  return TelegramRuntimeController(
    telegramClient: client,
    incomingTranslation: incoming,
    messages: messages,
    preferences: preferences,
  );
}

void main() {
  test(
    'projects completed avatar and message downloads into the chat UI',
    () async {
      final client = RuntimeTelegramClient()
        ..summaries = const [
          TelegramChatSummary(
            chatId: ChatId(9),
            title: 'Chat',
            lastActivityUnixMilliseconds: 1,
            avatarFileId: 70,
          ),
        ];
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final translationApi = NoopTranslationApi();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: translationApi,
          messages: messages,
          requestKeyFactory: () => 'download-projection',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      client.updatesController.add(
        const TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 91,
          text: '',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.photo,
            fileId: 71,
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      client.updatesController.add(
        const TelegramLocalFileUpdate(
          fileId: 70,
          localPath: r'C:\tdlib\avatar.jpg',
          isDownloadingCompleted: true,
          isDownloadingActive: false,
        ),
      );
      client.updatesController.add(
        const TelegramLocalFileUpdate(
          fileId: 71,
          localPath: r'C:\tdlib\photo.jpg',
          isDownloadingCompleted: true,
          isDownloadingActive: false,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final thread = runtime.presentationState.threads.single;
      expect(thread.summary.avatarLocalPath, r'C:\tdlib\avatar.jpg');
      expect(thread.messages.single.media?.localPath, r'C:\tdlib\photo.jpg');
      await runtime.close();
    },
  );

  test('failed start removes update subscription and allows retry', () async {
    final client = FailingStartTelegramClient();
    final runtime = subject(client);

    await expectLater(
      runtime.start(configuration()),
      throwsA(isA<StateError>()),
    );
    expect(client.updatesController.hasListener, isFalse);

    client.failStart = false;
    await runtime.start(configuration());
    expect(client.startCalls, 2);
    expect(client.updatesController.hasListener, isTrue);

    await runtime.close();
  });

  test('manual translation refreshes the runtime thread projection', () async {
    final client = RuntimeTelegramClient();
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'Indonesian',
    );
    final messages = ChatMessageReducer();
    final incoming = IncomingTranslationController(
      preferences: preferences,
      translationApi: NoopTranslationApi(),
      messages: messages,
      requestKeyFactory: () => 'manual-translation',
    );
    final runtime = TelegramRuntimeController(
      telegramClient: client,
      incomingTranslation: incoming,
      messages: messages,
      preferences: preferences,
    );

    await runtime.start(configuration());
    client.updatesController.add(
      const TelegramConnectionUpdate(TelegramConnectionState.ready),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    client.updatesController.add(
      const TelegramMessageUpdate(
        chatId: ChatId(9),
        messageId: 11,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    await runtime.translateMessage(chatId: const ChatId(9), messageId: 11);

    expect(
      runtime.presentationState.threads.single.messages.single.translatedText,
      'hello',
    );
    await runtime.close();
  });

  test(
    'backend failure never hides a hydrated TDLib account or chats',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Indonesian',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'hydrate-failure',
        ),
        messages: messages,
        preferences: preferences,
        subscriptionLoader: () async => throw StateError('not authenticated'),
      );

      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(runtime.presentationState.account?.userId, 7);
      expect(
        runtime.presentationState.threads.single.summary.chatId,
        const ChatId(9),
      );
      expect(runtime.presentationState.subscription, isNull);
      await runtime.close();
    },
  );

  test(
    'chat metadata updates reorder and move chats without duplicating threads',
    () async {
      final client = RuntimeTelegramClient();
      client.summaries = const [
        TelegramChatSummary(
          chatId: ChatId(9),
          title: 'First',
          lastActivityUnixMilliseconds: 1,
          listOrder: 20,
        ),
        TelegramChatSummary(
          chatId: ChatId(10),
          title: 'Second',
          lastActivityUnixMilliseconds: 1,
          listOrder: 10,
        ),
      ];
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'metadata',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        runtime.presentationState.threads.map(
          (thread) => thread.summary.chatId,
        ),
        [const ChatId(9), const ChatId(10)],
      );
      client.updatesController.add(
        const TelegramChatSummaryUpdate(
          TelegramChatSummary(
            chatId: ChatId(10),
            title: 'Second renamed',
            lastActivityUnixMilliseconds: 2,
            listOrder: 30,
            isArchived: true,
            unreadCount: 3,
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final threads = runtime.presentationState.threads;
      expect(threads, hasLength(2));
      expect(threads.first.summary.chatId, const ChatId(10));
      expect(threads.first.summary.title, 'Second renamed');
      expect(threads.first.summary.isArchived, isTrue);
      expect(threads.first.summary.unreadCount, 3);
      await runtime.close();
    },
  );

  test('loading another TDLib chat page adds only new threads', () async {
    final client = RuntimeTelegramClient()..hasMoreChats = true;
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'English',
    );
    final messages = ChatMessageReducer();
    final runtime = TelegramRuntimeController(
      telegramClient: client,
      incomingTranslation: IncomingTranslationController(
        preferences: preferences,
        translationApi: NoopTranslationApi(),
        messages: messages,
        requestKeyFactory: () => 'page',
      ),
      messages: messages,
      preferences: preferences,
    );
    await runtime.start(configuration());
    client.updatesController.add(
      const TelegramConnectionUpdate(TelegramConnectionState.ready),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(runtime.presentationState.threads, hasLength(1));
    client.summaries = const [
      TelegramChatSummary(
        chatId: ChatId(9),
        title: 'Chat',
        lastActivityUnixMilliseconds: 1,
      ),
      TelegramChatSummary(
        chatId: ChatId(10),
        title: 'Later',
        lastActivityUnixMilliseconds: 2,
      ),
    ];
    await runtime.loadMoreChats();
    expect(runtime.presentationState.threads, hasLength(2));
    expect(runtime.presentationState.threads.first.summary.title, 'Later');
    await runtime.close();
  });

  test(
    'backend metadata loaders retain independent successful results',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final history = PaymentHistory(
        serverTime: DateTime.utc(2026, 12, 2),
        invoiceValiditySeconds: 1800,
        invoices: const [],
      );
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'metadata-load',
        ),
        messages: messages,
        preferences: preferences,
        subscriptionLoader: () async => throw StateError('subscription failed'),
        paymentHistoryLoader: () async => history,
      );

      await expectLater(runtime.refreshBackendMetadata(), throwsStateError);

      expect(runtime.presentationState.subscription, isNull);
      expect(runtime.presentationState.paymentHistory, same(history));
      await runtime.close();
    },
  );

  test(
    'discovers a new private chat when its first live message arrives',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final translationApi = NoopTranslationApi();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: translationApi,
          messages: messages,
          requestKeyFactory: () => 'new-chat',
        ),
        messages: messages,
        preferences: preferences,
      );

      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      client.summaries = [
        ...client.summaries,
        const TelegramChatSummary(
          chatId: ChatId(10),
          title: 'New private chat',
          lastActivityUnixMilliseconds: 2,
        ),
      ];

      client.updatesController.add(
        const TelegramMessageUpdate(
          chatId: ChatId(10),
          messageId: 1,
          text: 'hello',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.live,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final thread = runtime.presentationState.threads.singleWhere(
        (item) => item.summary.chatId == const ChatId(10),
      );
      expect(thread.summary.title, 'New private chat');
      expect(thread.messages.single.originalText, 'hello');
      await runtime.close();
    },
  );

  test(
    'cancels an in-flight message translation in the runtime projection',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final api = DelayedTranslationApi();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: api,
          messages: messages,
          requestKeyFactory: () => 'cancel-message',
        ),
        messages: messages,
        preferences: preferences,
      );

      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      client.updatesController.add(
        const TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 12,
          text: 'cancel me',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.live,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final pending = runtime.translateMessage(
        chatId: const ChatId(9),
        messageId: 12,
      );
      await Future<void>.delayed(Duration.zero);
      await runtime.cancelMessageTranslation(
        chatId: const ChatId(9),
        messageId: 12,
      );
      api.result.complete(
        const TranslationApiResult(
          requestKey: 'cancel-message',
          translatedText: 'late result',
          sourceCharacters: 9,
        ),
      );
      await pending;

      final message = runtime.presentationState.threads.single.messages.single;
      expect(message.translationPhase, LocalTranslationPhase.cancelled);
      expect(message.translatedText, isNull);
      expect(api.cancelCalls, 1);
      await runtime.close();
    },
  );

  test(
    'removes TDLib-deleted messages from the in-memory projection',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'delete-update',
        ),
        messages: messages,
        preferences: preferences,
      );

      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      client.updatesController.add(
        const TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 91,
          text: 'remove me',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.live,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(runtime.presentationState.threads.single.messages, hasLength(1));

      client.updatesController.add(
        const TelegramMessagesDeletedUpdate(
          chatId: ChatId(9),
          messageIds: [91],
          isPermanent: true,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(runtime.presentationState.threads.single.messages, isEmpty);
      await runtime.close();
    },
  );

  test(
    'rekeys temporary outgoing identity and applies Telegram read status',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'send-lifecycle',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      client.updatesController.add(
        const TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: -5,
          text: 'outgoing',
          isOutgoing: true,
          delivery: TelegramUpdateDelivery.live,
          status: TelegramMessageStatus.sending,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      client.updatesController.add(
        const TelegramMessageIdentityChangedUpdate(
          chatId: ChatId(9),
          oldMessageId: -5,
          message: TelegramMessageUpdate(
            chatId: ChatId(9),
            messageId: 500,
            text: 'outgoing',
            isOutgoing: true,
            delivery: TelegramUpdateDelivery.live,
            status: TelegramMessageStatus.sent,
          ),
        ),
      );
      client.updatesController.add(
        const TelegramOutgoingReadUpdate(
          chatId: ChatId(9),
          lastReadMessageId: 500,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final projected =
          runtime.presentationState.threads.single.messages.single;
      expect(projected.identity.messageId, 500);
      expect(projected.status, TelegramMessageStatus.read);
      await runtime.close();
    },
  );

  test('incoming read cursor updates message and chat unread badge', () async {
    final client = RuntimeTelegramClient();
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'English',
    );
    final messages = ChatMessageReducer();
    final runtime = TelegramRuntimeController(
      telegramClient: client,
      incomingTranslation: IncomingTranslationController(
        preferences: preferences,
        translationApi: NoopTranslationApi(),
        messages: messages,
        requestKeyFactory: () => 'incoming-read',
      ),
      messages: messages,
      preferences: preferences,
    );
    await runtime.start(configuration());
    client.updatesController.add(
      const TelegramConnectionUpdate(TelegramConnectionState.ready),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    client.updatesController.add(
      const TelegramMessageUpdate(
        chatId: ChatId(9),
        messageId: 90,
        text: 'read',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
      ),
    );
    client.updatesController.add(
      const TelegramIncomingReadUpdate(
        chatId: ChatId(9),
        lastReadInboxMessageId: 90,
        unreadCount: 0,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final thread = runtime.presentationState.threads.single;
    expect(thread.summary.unreadCount, 0);
    expect(thread.messages.single.status, TelegramMessageStatus.read);
    await runtime.close();
  });

  test(
    'loads synchronized history into the selected chat without translation',
    () async {
      final client = RuntimeTelegramClient();
      client.history = const [
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 101,
          text: 'existing history',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
      ];
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final historyTranslationApi = NoopTranslationApi();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: historyTranslationApi,
          messages: messages,
          requestKeyFactory: () => 'history-runtime',
        ),
        messages: messages,
        preferences: preferences,
      );

      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await runtime.loadChatHistory(const ChatId(9));

      final projected =
          runtime.presentationState.threads.single.messages.single;
      expect(projected.originalText, 'existing history');
      expect(projected.translationPhase, LocalTranslationPhase.none);
      expect(historyTranslationApi.translateCalls, 0);
      expect(client.historyCalls, 1);
      expect(client.viewedMessageIds, [101]);
      await runtime.loadChatHistory(const ChatId(9));
      expect(client.historyCalls, 1);
      expect(client.viewedMessageIds, [101, 101]);
      await runtime.close();
    },
  );

  test(
    'paginates older history by TDLib message ID in chronological order',
    () async {
      final client = RuntimeTelegramClient()
        ..history = [
          for (var id = 1; id <= 5; id++)
            TelegramMessageUpdate(
              chatId: const ChatId(9),
              messageId: id,
              text: 'message-$id',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
            ),
        ];
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'pagination-runtime',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await runtime.loadChatHistory(const ChatId(9), limit: 2);
      expect(
        runtime.presentationState.threads.single.messages.map(
          (message) => message.identity.messageId,
        ),
        [4, 5],
      );
      expect(runtime.historyStateFor(const ChatId(9)).hasOlderMessages, isTrue);

      await runtime.loadOlderChatHistory(const ChatId(9), limit: 2);
      expect(client.historyCursors, [0, 4]);
      expect(
        runtime.presentationState.threads.single.messages.map(
          (message) => message.identity.messageId,
        ),
        [3, 4, 5],
      );

      await runtime.loadOlderChatHistory(const ChatId(9), limit: 2);
      expect(client.historyCursors, [0, 4, 3]);
      expect(
        runtime.presentationState.threads.single.messages.map(
          (message) => message.identity.messageId,
        ),
        [2, 3, 4, 5],
      );

      await runtime.loadOlderChatHistory(const ChatId(9), limit: 2);
      expect(client.historyCursors, [0, 4, 3, 2]);
      expect(
        runtime.presentationState.threads.single.messages.map(
          (message) => message.identity.messageId,
        ),
        [1, 2, 3, 4, 5],
      );

      await runtime.loadOlderChatHistory(const ChatId(9), limit: 2);
      expect(client.historyCursors, [0, 4, 3, 2, 1]);
      expect(
        runtime.historyStateFor(const ChatId(9)).hasOlderMessages,
        isFalse,
      );
      await runtime.loadOlderChatHistory(const ChatId(9), limit: 2);
      expect(client.historyCalls, 5);
      await runtime.close();
    },
  );

  test(
    'failed history is visible and can be retried without a false empty state',
    () async {
      final client = RuntimeTelegramClient()
        ..historyFailure = StateError('offline');
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'history-retry-runtime',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await runtime.loadChatHistory(const ChatId(9));
      expect(
        runtime.historyStateFor(const ChatId(9)).phase,
        ChatHistoryPhase.failed,
      );
      expect(runtime.presentationState.threads.single.messages, isEmpty);

      client
        ..historyFailure = null
        ..history = const [
          TelegramMessageUpdate(
            chatId: ChatId(9),
            messageId: 201,
            text: 'cached locally',
            isOutgoing: false,
            delivery: TelegramUpdateDelivery.synchronized,
          ),
        ];
      await runtime.loadChatHistory(const ChatId(9));
      expect(
        runtime.historyStateFor(const ChatId(9)).phase,
        ChatHistoryPhase.loaded,
      );
      expect(
        runtime.presentationState.threads.single.messages.single.originalText,
        'cached locally',
      );
      expect(client.historyCalls, 2);
      await runtime.close();
    },
  );

  test(
    'loads newer history from an explicit anchor without duplicates',
    () async {
      final client = RuntimeTelegramClient()
        ..history = [
          for (var id = 1; id <= 5; id++)
            TelegramMessageUpdate(
              chatId: const ChatId(9),
              messageId: id,
              text: 'message-$id',
              isOutgoing: false,
              delivery: TelegramUpdateDelivery.synchronized,
            ),
        ];
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'forward-pagination-runtime',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await runtime.loadChatHistory(
        const ChatId(9),
        limit: 2,
        fromMessageId: 3,
      );
      expect(runtime.historyStateFor(const ChatId(9)).hasNewerMessages, isTrue);
      await runtime.loadNewerChatHistory(const ChatId(9), limit: 2);
      expect(client.historyDirections, [
        TelegramChatHistoryDirection.backward,
        TelegramChatHistoryDirection.forward,
      ]);
      expect(
        runtime.presentationState.threads.single.messages.map(
          (message) => message.identity.messageId,
        ),
        [1, 2, 4, 5],
      );
      await runtime.close();
    },
  );

  test(
    'late history cannot replace a live update or resurrect a TDLib deletion',
    () async {
      final client = RuntimeTelegramClient();
      final pendingPage = Completer<List<TelegramMessageUpdate>>();
      client.nextHistoryResponse = pendingPage;
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'history-race-runtime',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final historyLoad = runtime.loadChatHistory(const ChatId(9));
      client.updatesController
        ..add(
          const TelegramMessageUpdate(
            chatId: ChatId(9),
            messageId: 302,
            text: 'live edit wins',
            isOutgoing: false,
            delivery: TelegramUpdateDelivery.live,
          ),
        )
        ..add(
          const TelegramMessagesDeletedUpdate(
            chatId: ChatId(9),
            messageIds: [301],
            isPermanent: true,
          ),
        );
      await Future<void>.delayed(Duration.zero);
      pendingPage.complete(const [
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 301,
          text: 'deleted message',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 302,
          text: 'stale history version',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
      ]);
      await historyLoad;

      final projected = runtime.presentationState.threads.single.messages;
      expect(projected.map((message) => message.identity.messageId), [302]);
      expect(projected.single.originalText, 'live edit wins');
      expect(projected.single.delivery, TelegramUpdateDelivery.live);
      await runtime.close();
    },
  );

  test(
    'runtime close preserves Telegram state and never invokes unlink cleanup',
    () async {
      final client = RuntimeTelegramClient();
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'close-runtime',
        ),
        messages: messages,
        preferences: preferences,
      );
      await runtime.start(configuration());
      await runtime.close();
      expect(client.destroyCalls, 0);
    },
  );

  test('only one older-history request can run per chat at a time', () async {
    final client = RuntimeTelegramClient()
      ..history = const [
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 399,
          text: 'oldest',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 401,
          text: 'newest',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 400,
          text: 'older',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
      ];
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'English',
    );
    final messages = ChatMessageReducer();
    final runtime = TelegramRuntimeController(
      telegramClient: client,
      incomingTranslation: IncomingTranslationController(
        preferences: preferences,
        translationApi: NoopTranslationApi(),
        messages: messages,
        requestKeyFactory: () => 'history-concurrency-runtime',
      ),
      messages: messages,
      preferences: preferences,
    );
    await runtime.start(configuration());
    client.updatesController.add(
      const TelegramConnectionUpdate(TelegramConnectionState.ready),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await runtime.loadChatHistory(const ChatId(9), limit: 2);

    final pendingPage = Completer<List<TelegramMessageUpdate>>();
    client.nextHistoryResponse = pendingPage;
    final firstRequest = runtime.loadOlderChatHistory(
      const ChatId(9),
      limit: 2,
    );
    final duplicateRequest = runtime.loadOlderChatHistory(
      const ChatId(9),
      limit: 2,
    );
    expect(client.historyCalls, 2);
    expect(runtime.historyStateFor(const ChatId(9)).isLoadingOlder, isTrue);
    pendingPage.complete(const [
      TelegramMessageUpdate(
        chatId: ChatId(9),
        messageId: 399,
        text: 'oldest',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
      ),
      TelegramMessageUpdate(
        chatId: ChatId(9),
        messageId: 400,
        text: 'older',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
      ),
    ]);
    await Future.wait([firstRequest, duplicateRequest]);
    expect(client.historyCalls, 2);
    expect(runtime.historyStateFor(const ChatId(9)).hasOlderMessages, isTrue);
    await runtime.close();
  });

  test(
    'backend metadata failure does not prevent local TDLib history',
    () async {
      final client = RuntimeTelegramClient()
        ..history = const [
          TelegramMessageUpdate(
            chatId: ChatId(9),
            messageId: 501,
            text: 'local-only history',
            isOutgoing: false,
            delivery: TelegramUpdateDelivery.synchronized,
          ),
        ];
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      final messages = ChatMessageReducer();
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
          messages: messages,
          requestKeyFactory: () => 'backend-independent-history',
        ),
        messages: messages,
        preferences: preferences,
        subscriptionLoader: () async => throw StateError('backend unavailable'),
      );
      await runtime.start(configuration());
      client.updatesController.add(
        const TelegramConnectionUpdate(TelegramConnectionState.ready),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await runtime.loadChatHistory(const ChatId(9));

      expect(
        runtime.presentationState.threads.single.messages.single.originalText,
        'local-only history',
      );
      await runtime.close();
    },
  );

  test(
    'a fresh runtime projects history still exposed by TDLib after restart',
    () async {
      const storedByTdlib = [
        TelegramMessageUpdate(
          chatId: ChatId(9),
          messageId: 601,
          text: 'history survives runtime restart',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
        ),
      ];
      for (var run = 0; run < 2; run++) {
        final client = RuntimeTelegramClient()..history = storedByTdlib;
        final preferences = TranslationPreferences(
          defaultTargetLanguage: 'English',
        );
        final messages = ChatMessageReducer();
        final runtime = TelegramRuntimeController(
          telegramClient: client,
          incomingTranslation: IncomingTranslationController(
            preferences: preferences,
            translationApi: NoopTranslationApi(),
            messages: messages,
            requestKeyFactory: () => 'runtime-restart-$run',
          ),
          messages: messages,
          preferences: preferences,
        );
        await runtime.start(configuration());
        client.updatesController.add(
          const TelegramConnectionUpdate(TelegramConnectionState.ready),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await runtime.loadChatHistory(const ChatId(9));

        expect(
          runtime.presentationState.threads.single.messages.single.originalText,
          'history survives runtime restart',
        );
        await runtime.close();
        expect(client.destroyCalls, 0);
      }
    },
  );
}
