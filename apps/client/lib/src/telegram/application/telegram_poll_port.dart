import '../../features/chat/domain/chat_id.dart';

abstract interface class TelegramPollPort {
  Future<void> setPollAnswer({
    required ChatId chatId,
    required int messageId,
    required List<int> optionIds,
  });
}
