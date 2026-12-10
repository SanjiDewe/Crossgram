import '../domain/telegram_models.dart';

/// Loads media messages for a known Telegram chat through TDLib.
abstract interface class TelegramChatMediaSearchPort {
  Future<List<TelegramMessageUpdate>> searchChatMedia(int chatId, {int limit});
}
