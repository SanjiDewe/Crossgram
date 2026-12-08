import '../domain/telegram_models.dart';

/// Search chat titles and public usernames using Telegram's local TDLib index.
abstract interface class TelegramChatSearchPort {
  Future<List<TelegramChatSummary>> searchChats(String query);
}
