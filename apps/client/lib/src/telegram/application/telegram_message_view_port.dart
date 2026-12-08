import '../../features/chat/domain/chat_id.dart';

/// Reports message IDs shown after a user opens a Telegram chat.
abstract interface class TelegramMessageViewPort {
  Future<void> viewMessages({
    required ChatId chatId,
    required List<int> messageIds,
  });
}
