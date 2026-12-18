import '../../features/chat/domain/chat_id.dart';

final class TelegramChatDraft {
  const TelegramChatDraft({required this.text});

  final String text;
}

abstract interface class TelegramChatDraftPort {
  Future<TelegramChatDraft?> loadChatDraft({
    required ChatId chatId,
    int? messageThreadId,
  });

  Future<void> saveChatDraft({
    required ChatId chatId,
    required String text,
    int? messageThreadId,
  });
}
