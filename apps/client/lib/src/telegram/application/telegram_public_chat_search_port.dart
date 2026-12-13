import '../domain/telegram_models.dart';

/// Searches Telegram's public chat index without sending the query elsewhere.
abstract interface class TelegramPublicChatSearchPort {
  Future<List<TelegramChatSummary>> searchPublicChats(String query);
}
