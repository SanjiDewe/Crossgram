import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

enum TelegramChatMemberRole {
  owner,
  administrator,
  member,
  restricted,
  left,
  banned,
  unknown,
}

final class TelegramChatMemberInfo {
  const TelegramChatMemberInfo({required this.role, this.customTitle});

  final TelegramChatMemberRole role;
  final String? customTitle;
}

final class TelegramChatMemberSummary {
  const TelegramChatMemberSummary({
    required this.userId,
    required this.displayName,
    required this.role,
    this.username,
  });

  final int userId;
  final String displayName;
  final TelegramChatMemberRole role;
  final String? username;
}

final class TelegramChatMemberAdminRights {
  const TelegramChatMemberAdminRights({
    this.canManageChat = false,
    this.canChangeInfo = false,
    this.canPostMessages = false,
    this.canEditMessages = false,
    this.canDeleteMessages = false,
    this.canInviteUsers = false,
    this.canRestrictMembers = false,
    this.canPinMessages = false,
    this.canManageVideoChats = false,
    this.canPromoteMembers = false,
    this.canManageTopics = false,
  });

  final bool canManageChat;
  final bool canChangeInfo;
  final bool canPostMessages;
  final bool canEditMessages;
  final bool canDeleteMessages;
  final bool canInviteUsers;
  final bool canRestrictMembers;
  final bool canPinMessages;
  final bool canManageVideoChats;
  final bool canPromoteMembers;
  final bool canManageTopics;

  TelegramChatMemberAdminRights copyWith({
    bool? canManageChat,
    bool? canChangeInfo,
    bool? canPostMessages,
    bool? canEditMessages,
    bool? canDeleteMessages,
    bool? canInviteUsers,
    bool? canRestrictMembers,
    bool? canPinMessages,
    bool? canManageVideoChats,
    bool? canPromoteMembers,
    bool? canManageTopics,
  }) => TelegramChatMemberAdminRights(
    canManageChat: canManageChat ?? this.canManageChat,
    canChangeInfo: canChangeInfo ?? this.canChangeInfo,
    canPostMessages: canPostMessages ?? this.canPostMessages,
    canEditMessages: canEditMessages ?? this.canEditMessages,
    canDeleteMessages: canDeleteMessages ?? this.canDeleteMessages,
    canInviteUsers: canInviteUsers ?? this.canInviteUsers,
    canRestrictMembers: canRestrictMembers ?? this.canRestrictMembers,
    canPinMessages: canPinMessages ?? this.canPinMessages,
    canManageVideoChats: canManageVideoChats ?? this.canManageVideoChats,
    canPromoteMembers: canPromoteMembers ?? this.canPromoteMembers,
    canManageTopics: canManageTopics ?? this.canManageTopics,
  );

  factory TelegramChatMemberAdminRights.fromTdlib(Object? value) {
    final rights = value is Map<String, dynamic> ? value : const {};
    return TelegramChatMemberAdminRights(
      canManageChat: rights['can_manage_chat'] == true,
      canChangeInfo: rights['can_change_info'] == true,
      canPostMessages: rights['can_post_messages'] == true,
      canEditMessages: rights['can_edit_messages'] == true,
      canDeleteMessages: rights['can_delete_messages'] == true,
      canInviteUsers: rights['can_invite_users'] == true,
      canRestrictMembers: rights['can_restrict_members'] == true,
      canPinMessages: rights['can_pin_messages'] == true,
      canManageVideoChats: rights['can_manage_video_chats'] == true,
      canPromoteMembers: rights['can_promote_members'] == true,
      canManageTopics: rights['can_manage_topics'] == true,
    );
  }

  Map<String, Object?> toTdlib() => {
    '@type': 'chatAdministratorRights',
    'can_manage_chat': canManageChat,
    'can_change_info': canChangeInfo,
    'can_post_messages': canPostMessages,
    'can_edit_messages': canEditMessages,
    'can_delete_messages': canDeleteMessages,
    'can_invite_users': canInviteUsers,
    'can_restrict_members': canRestrictMembers,
    'can_pin_messages': canPinMessages,
    'can_manage_video_chats': canManageVideoChats,
    'can_promote_members': canPromoteMembers,
    'can_manage_topics': canManageTopics,
  };
}

/// Reads the authoritative member status from TDLib for a peer shown in a
/// group, supergroup, or channel message.
abstract interface class TelegramChatMemberPort {
  Future<TelegramChatMemberInfo> getChatMemberInfo({
    required ChatId chatId,
    required TelegramMessageSender sender,
  });

  Future<List<TelegramChatMemberSummary>> loadChatMembers({
    required ChatId chatId,
    int limit = 50,
  });

  Future<bool> canManageChatMembers({required ChatId chatId});

  Future<bool> canPromoteChatMembers({required ChatId chatId});

  Future<void> banChatMember({required ChatId chatId, required int userId});

  Future<void> unbanChatMember({required ChatId chatId, required int userId});

  Future<void> restrictChatMember({
    required ChatId chatId,
    required int userId,
  });

  Future<void> unrestrictChatMember({
    required ChatId chatId,
    required int userId,
  });

  Future<void> promoteChatMember({
    required ChatId chatId,
    required int userId,
    required TelegramChatMemberAdminRights rights,
    String customTitle = '',
  });

  Future<void> demoteChatMember({required ChatId chatId, required int userId});
}
