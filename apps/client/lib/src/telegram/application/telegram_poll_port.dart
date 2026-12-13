import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

abstract interface class TelegramPollPort {
  Future<TelegramSendReceipt> sendPoll({
    required ChatId chatId,
    required String question,
    required List<String> options,
    required String idempotencyKey,
    bool isAnonymous = true,
    bool allowsMultipleAnswers = false,
    bool allowsRevoting = false,
    bool isQuiz = false,
    int? correctOptionId,
    String explanation = '',
  });

  Future<void> setPollAnswer({
    required ChatId chatId,
    required int messageId,
    required List<int> optionIds,
  });
}
