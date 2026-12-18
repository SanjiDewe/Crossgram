import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_story_models.dart';

abstract interface class TelegramStoryPort {
  Future<void> loadActiveStories();

  Future<List<TelegramStory>> loadChatActiveStories({required ChatId chatId});

  Future<TelegramStory> getStory({
    required ChatId posterChatId,
    required int storyId,
  });

  Future<void> openStory({required ChatId posterChatId, required int storyId});

  Future<void> closeStory({required ChatId posterChatId, required int storyId});

  Future<void> setStoryReaction({
    required ChatId posterChatId,
    required int storyId,
    String? reactionType,
  });

  Future<TelegramStory> postPhotoStory({
    required ChatId chatId,
    required String filePath,
    required TelegramStoryPrivacy privacy,
    required int activePeriod,
    required bool protectContent,
    String caption = '',
  });

  Future<TelegramStory> postVideoStory({
    required ChatId chatId,
    required String filePath,
    required double durationSeconds,
    required TelegramStoryPrivacy privacy,
    required int activePeriod,
    required bool protectContent,
    String caption = '',
  });
}
