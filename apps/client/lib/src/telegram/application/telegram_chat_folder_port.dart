import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

abstract interface class TelegramChatFolderPort {
  Future<List<TelegramChatSummary>> loadFolderChats({
    required int folderId,
    required int limit,
  });

  Future<void> createFolder(String name);

  Future<void> deleteFolder(int folderId);

  Future<void> addChatToFolder({required ChatId chatId, required int folderId});

  Future<void> removeChatFromFolder({
    required ChatId chatId,
    required int folderId,
  });
}
