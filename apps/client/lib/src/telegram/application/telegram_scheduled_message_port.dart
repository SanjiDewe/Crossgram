import '../domain/telegram_models.dart';
import '../../features/chat/domain/chat_id.dart';

/// Sends text using TDLib's scheduled-message state.
abstract interface class TelegramScheduledMessagePort {
  Future<List<TelegramScheduledMessage>> loadScheduledMessages({
    required ChatId chatId,
  });

  Future<void> cancelScheduledMessage({
    required ChatId chatId,
    required int messageId,
  });

  Future<TelegramSendReceipt> sendScheduledText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    required DateTime scheduleAt,
    int? messageThreadId,
  });

  Future<TelegramSendReceipt> sendWhenOnlineText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  });

  Future<TelegramSendReceipt> sendSilentlyText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  });
}
