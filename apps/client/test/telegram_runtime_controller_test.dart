import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/application/telegram_runtime_controller.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/incoming_translation_controller.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_api_port.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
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
  Future<List<TelegramChatSummary>> loadPrivateChats({
    required int limit,
  }) async => const [];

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
}
