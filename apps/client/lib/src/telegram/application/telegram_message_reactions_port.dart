import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

/// TDLib-backed message reaction operations. The implementation must return
/// only reactions reported as available for the current account.
abstract interface class TelegramMessageReactionsPort {
  Future<List<TelegramAvailableReaction>> loadAvailableReactions();

  Future<void> setMessageReaction({
    required ChatId chatId,
    required int messageId,
    required TelegramAvailableReaction reaction,
    required bool selected,
  });
}
