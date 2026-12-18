import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

final class TelegramForumTopic {
  const TelegramForumTopic({
    required this.chatId,
    required this.messageThreadId,
    required this.name,
    required this.isGeneral,
    required this.isClosed,
    required this.isHidden,
    required this.isPinned,
    required this.unreadCount,
    this.iconColor,
    this.iconCustomEmojiId,
  });

  final ChatId chatId;
  final int messageThreadId;
  final String name;
  final bool isGeneral;
  final bool isClosed;
  final bool isHidden;
  final bool isPinned;
  final int unreadCount;
  final int? iconColor;
  final String? iconCustomEmojiId;
}

abstract interface class TelegramForumTopicPort {
  Future<List<TelegramForumTopic>> loadForumTopics({
    required ChatId chatId,
    String query = '',
    int limit = 100,
  });

  Future<List<TelegramMessageUpdate>> loadForumTopicHistory({
    required ChatId chatId,
    required int messageThreadId,
    int fromMessageId = 0,
    int limit = 100,
  });
}
