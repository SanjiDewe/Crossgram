import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

enum TelegramChatHistoryDirection { backward, forward }

abstract interface class TelegramChatHistoryPort {
  /// Loads Telegram message history as synchronized projection data.
  ///
  /// Callers must not treat these entries as new live messages or trigger
  /// automatic translation backfill.
  Future<List<TelegramMessageUpdate>> loadHistory({
    required ChatId chatId,
    required int limit,
    int fromMessageId = 0,
    TelegramChatHistoryDirection direction =
        TelegramChatHistoryDirection.backward,
  });
}
