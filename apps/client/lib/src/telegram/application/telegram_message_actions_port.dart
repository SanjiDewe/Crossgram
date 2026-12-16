import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

/// Standard Telegram message actions kept separate from the minimal send port.
///
/// This lets tests and non-TDLib adapters implement [TelegramClientPort] without
/// pretending that edit/delete/forward capabilities are available.
abstract interface class TelegramMessageActionsPort {
  Future<TelegramSendReceipt> replyText({
    required ChatId chatId,
    required int replyToMessageId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  });

  Future<void> editText({
    required ChatId chatId,
    required int messageId,
    required String text,
  });

  Future<void> editCaption({
    required ChatId chatId,
    required int messageId,
    required String caption,
  });

  Future<void> deleteMessage({
    required ChatId chatId,
    required int messageId,
    required bool revoke,
  });

  Future<void> setMessagePinned({
    required ChatId chatId,
    required int messageId,
    required bool pinned,
  });

  Future<TelegramForwardReceipt> forwardMessage({
    required ChatId fromChatId,
    required int messageId,
    required ChatId toChatId,
  });
}
