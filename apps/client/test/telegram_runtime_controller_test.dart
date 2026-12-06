import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/application/telegram_runtime_controller.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_api.dart';
import 'package:sanovabase_client/src/features/translation/application/incoming_translation_controller.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_api_port.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_history_port.dart';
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
    implements TelegramClientPort, TelegramChatHistoryPort {
  final updatesController = StreamController<TelegramUpdate>.broadcast();
  List<TelegramChatSummary> summaries = const [
    TelegramChatSummary(
      chatId: ChatId(9),
      title: 'Chat',
      lastActivityUnixMilliseconds: 1,
    ),
  ];
  int historyCalls = 0;
  List<TelegramMessageUpdate> history = const [];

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
  }) async {
    historyCalls += 1;
    return history
        .where((message) => message.chatId == chatId)
        .take(limit)
        .toList(growable: false);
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
  Future<LocalTelegramDeletionResult> destroyLocalSession() async =>
      const LocalTelegramDeletionResult(
        databaseDeleted: true,
        encryptionKeyDeleted: true,
        cacheDeleted: true,
      );
}

final class NoopTranslationApi implements TranslationApiPort {
  @override
  Future<void> cancel({required String requestKey}) async {}

  @override
  Future<TranslationApiResult> translate({
    required String requestKey,
    required ChatId chatId,
    required String sourceText,
    required String targetLanguage,
  }) async => TranslationApiResult(
    requestKey: requestKey,
    translatedText: sourceText,
    sourceCharacters: sourceText.length,
  );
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
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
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
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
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
      final runtime = TelegramRuntimeController(
        telegramClient: client,
        incomingTranslation: IncomingTranslationController(
          preferences: preferences,
          translationApi: NoopTranslationApi(),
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
      expect(client.historyCalls, 1);
      await runtime.loadChatHistory(const ChatId(9));
      expect(client.historyCalls, 1);
      await runtime.close();
    },
  );
}
