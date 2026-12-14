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

/// Reads the authoritative member status from TDLib for a peer shown in a
/// group, supergroup, or channel message.
abstract interface class TelegramChatMemberPort {
  Future<TelegramChatMemberInfo> getChatMemberInfo({
    required ChatId chatId,
    required TelegramMessageSender sender,
  });
}
