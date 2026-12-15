import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

abstract interface class TelegramChatPinnedMessagePort {
  Future<TelegramMessageUpdate?> loadPinnedMessage({required ChatId chatId});
}
