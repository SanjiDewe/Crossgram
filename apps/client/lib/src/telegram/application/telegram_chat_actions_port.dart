import '../../features/chat/domain/chat_id.dart';

/// Chat-list actions delegated to Telegram and subject to the account's rights.
abstract interface class TelegramChatActionsPort {
  Future<void> setArchived({required ChatId chatId, required bool archived});

  Future<void> setPinned({required ChatId chatId, required bool pinned});

  Future<void> setMarkedUnread({required ChatId chatId, required bool unread});

  Future<void> setMuted({required ChatId chatId, required bool muted});

  /// Clears this device/account's chat history according to TDLib's chat
  /// semantics. The caller must obtain explicit confirmation first.
  Future<void> clearHistory({required ChatId chatId});
}
