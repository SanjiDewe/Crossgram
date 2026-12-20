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

  /// Leaves a group, supergroup, or channel. TDLib remains the authority on
  /// whether the account is allowed to leave the target chat.
  Future<void> leaveChat({required ChatId chatId});

  Future<void> joinChat({required ChatId chatId});

  Future<void> joinChatByInviteLink({required String inviteLink});
}
