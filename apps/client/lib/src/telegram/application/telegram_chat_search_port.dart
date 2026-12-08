import '../domain/telegram_models.dart';

/// Search chat titles and public usernames using Telegram's local TDLib index.
abstract interface class TelegramChatSearchPort {
  Future<List<TelegramChatSummary>> searchChats(String query);
}

/// Optional TDLib-backed discovery beyond chats already in the local list.
abstract interface class TelegramExpandedSearchPort {
  Future<List<TelegramChatSummary>> searchContacts(String query);

  /// Searches message text in the main and archived chat lists.
  Future<List<TelegramSearchedMessage>> searchMessages(String query);
}

final class TelegramSearchedMessage {
  const TelegramSearchedMessage({required this.chat, required this.message});

  final TelegramChatSummary chat;
  final TelegramMessageUpdate message;
}
