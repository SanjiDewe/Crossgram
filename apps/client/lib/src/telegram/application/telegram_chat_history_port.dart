import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

abstract interface class TelegramChatHistoryPort {
  /// Loads Telegram history as synchronized projection data.
  ///
  /// Callers must not treat these entries as new live messages or trigger
  /// automatic translation backfill.
  Future<List<TelegramMessageUpdate>> loadTextHistory({
    required ChatId chatId,
    required int limit,
  });
}
