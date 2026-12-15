import '../domain/telegram_models.dart';

/// Search chat titles and public usernames using Telegram's local TDLib index.
abstract interface class TelegramChatSearchPort {
  Future<List<TelegramChatSummary>> searchChats(String query);
}

/// Content filters supported by TDLib's server-backed message search.
enum TelegramMessageSearchFilter {
  all,
  photo,
  video,
  photoAndVideo,
  audio,
  voiceNote,
  document,
  url,
}

enum TelegramMessageSearchChatType {
  all,
  privateChat,
  basicGroup,
  supergroup,
  channel,
}

/// Optional TDLib-backed discovery beyond chats already in the local list.
abstract interface class TelegramExpandedSearchPort {
  Future<List<TelegramChatSummary>> searchContacts(String query);

  /// Searches message text in the main and archived chat lists.
  Future<List<TelegramSearchedMessage>> searchMessages(
    String query, {
    TelegramMessageSearchFilter filter = TelegramMessageSearchFilter.all,
    TelegramMessageSearchChatType chatType = TelegramMessageSearchChatType.all,
    DateTime? fromDate,
    DateTime? toDate,
    int? senderUserId,
  });
}

/// Optional cursor-aware message search. Telegram returns an independent
/// cursor for each chat list, so callers must retain both offsets.
abstract interface class TelegramMessageSearchPaginationPort {
  Future<TelegramSearchedMessagePage> searchMessagesPage(
    String query, {
    String mainOffset,
    String archiveOffset,
    TelegramMessageSearchFilter filter = TelegramMessageSearchFilter.all,
    TelegramMessageSearchChatType chatType = TelegramMessageSearchChatType.all,
    DateTime? fromDate,
    DateTime? toDate,
    int? senderUserId,
  });
}

final class TelegramSearchedMessage {
  const TelegramSearchedMessage({required this.chat, required this.message});

  final TelegramChatSummary chat;
  final TelegramMessageUpdate message;
}

final class TelegramSearchedMessagePage {
  const TelegramSearchedMessagePage({
    required this.results,
    required this.mainOffset,
    required this.archiveOffset,
  });

  final List<TelegramSearchedMessage> results;
  final String mainOffset;
  final String archiveOffset;

  bool get hasMore => mainOffset.isNotEmpty || archiveOffset.isNotEmpty;
}
