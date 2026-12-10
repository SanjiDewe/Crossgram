import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

/// Sends the transient activity shown to other Telegram participants while
/// the local user is composing or recording a message.
abstract interface class TelegramChatActivityPort {
  Future<void> sendChatActivity({
    required ChatId chatId,
    required TelegramChatActivityKind? activity,
  });
}
