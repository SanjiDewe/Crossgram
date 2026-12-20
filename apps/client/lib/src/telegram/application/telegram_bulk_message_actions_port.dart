import '../../features/chat/domain/chat_id.dart';

abstract interface class TelegramBulkMessageActionsPort {
  Future<void> deleteMessages({
    required ChatId chatId,
    required List<int> messageIds,
    required bool revoke,
  });

  Future<void> forwardMessages({
    required ChatId fromChatId,
    required List<int> messageIds,
    required ChatId toChatId,
  });
}
