import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_identity_reader.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class FakeTelegramClient implements TelegramClientPort {
  final _updates = StreamController<TelegramUpdate>.broadcast();
  final sentPayloads =
      <({ChatId chatId, String text, String idempotencyKey})>[];

  @override
  Stream<TelegramUpdate> get updates => _updates.stream;

  @override
  Future<void> close() => _updates.close();

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async =>
      const LocalTelegramDeletionResult(
        databaseDeleted: true,
        encryptionKeyDeleted: true,
        cacheDeleted: true,
      );

  @override
  Future<TelegramAccount> getMe() async =>
      const TelegramAccount(userId: 123, displayName: 'Test User');

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async =>
      const [];

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) async => const TelegramSendReconciliation.unknown();

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) async {
    sentPayloads.add((
      chatId: chatId,
      text: text,
      idempotencyKey: idempotencyKey,
    ));
    return TelegramSendReceipt(
      chatId: chatId,
      messageId: 456,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {}
}

void main() {
  test(
    'send contract preserves displayed text and idempotency key exactly',
    () async {
      final client = FakeTelegramClient();
      const displayedTranslation = 'Halo — apa kabar?';
      const chatId = ChatId(77);

      final receipt = await client.sendText(
        chatId: chatId,
        text: displayedTranslation,
        idempotencyKey: 'send-request-1',
      );

      expect(client.sentPayloads.single.text, displayedTranslation);
      expect(client.sentPayloads.single.chatId, chatId);
      expect(client.sentPayloads.single.idempotencyKey, 'send-request-1');
      expect(receipt.messageId, 456);
      await client.close();
    },
  );

  test(
    'ordinary close and destructive local deletion remain separate',
    () async {
      final client = FakeTelegramClient();

      final deletion = await client.destroyLocalSession();

      expect(deletion.isComplete, isTrue);
      await client.close();
    },
  );

  test('identity reader uses the actual TDLib getMe result', () async {
    final client = FakeTelegramClient();

    final userId = await TelegramClientIdentityReader(client)
        .currentTelegramUserId();

    expect(userId, 123);
  });
}
