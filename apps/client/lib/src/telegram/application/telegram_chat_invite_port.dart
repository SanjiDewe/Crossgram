import '../../features/chat/domain/chat_id.dart';

final class TelegramChatInviteLink {
  const TelegramChatInviteLink({
    required this.link,
    this.name = '',
    this.memberLimit = 0,
    this.createsJoinRequest = false,
    this.isRevoked = false,
  });

  final String link;
  final String name;
  final int memberLimit;
  final bool createsJoinRequest;
  final bool isRevoked;
}

final class TelegramChatJoinRequest {
  const TelegramChatJoinRequest({
    required this.userId,
    required this.displayName,
    required this.dateUnixSeconds,
    this.bio,
    this.inviteLink,
  });

  final int userId;
  final String displayName;
  final int dateUnixSeconds;
  final String? bio;
  final String? inviteLink;
}

abstract interface class TelegramChatInvitePort {
  Future<bool> canManageInviteLinks({required ChatId chatId});

  Future<List<TelegramChatInviteLink>> loadInviteLinks({
    required ChatId chatId,
    int limit = 20,
  });

  Future<TelegramChatInviteLink> createInviteLink({
    required ChatId chatId,
    String name = '',
    int memberLimit = 0,
    bool createsJoinRequest = false,
  });

  Future<void> revokeInviteLink({
    required ChatId chatId,
    required String inviteLink,
  });

  Future<List<TelegramChatJoinRequest>> loadJoinRequests({
    required ChatId chatId,
    int limit = 50,
  });

  Future<void> processJoinRequest({
    required ChatId chatId,
    required int userId,
    required bool approve,
  });
}
