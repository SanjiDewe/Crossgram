import '../../features/chat/domain/chat_id.dart';
import 'telegram_models.dart';

enum TelegramSecretChatState { pending, ready, closed }

final class TelegramSecretChat {
  const TelegramSecretChat({
    required this.id,
    required this.userId,
    required this.state,
    required this.isOutbound,
    required this.keyHash,
    required this.layer,
  });

  final int id;
  final int userId;
  final TelegramSecretChatState state;
  final bool isOutbound;
  final List<int> keyHash;
  final int layer;

  ChatId get chatId => ChatId(-id);
}

final class TelegramSecretChatUpdate extends TelegramUpdate {
  const TelegramSecretChatUpdate(this.secretChat);

  final TelegramSecretChat secretChat;
}
