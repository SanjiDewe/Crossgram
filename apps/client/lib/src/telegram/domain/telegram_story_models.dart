import '../../features/chat/domain/chat_id.dart';
import 'telegram_models.dart';

enum TelegramStoryPrivacy { everyone, contacts, closeFriends, selectedUsers }

enum TelegramStoryContentKind { photo, video, live, unsupported }

final class TelegramStory {
  const TelegramStory({
    required this.posterChatId,
    required this.storyId,
    required this.dateUnixSeconds,
    required this.contentKind,
    required this.caption,
    required this.isBeingPosted,
    required this.isBeingEdited,
    required this.isEdited,
    required this.isPostedToChatPage,
    required this.isVisibleOnlyForSelf,
    required this.canBeDeleted,
    required this.canBeEdited,
    required this.canBeReplied,
    required this.canSetPrivacySettings,
    required this.canTogglePostedToChatPage,
    this.mediaFileId,
    this.mediaLocalPath,
    this.mediaThumbnailFileId,
    this.mediaThumbnailLocalPath,
    this.viewCount = 0,
    this.reactionCount = 0,
    this.chosenReactionType,
    this.privacy,
  });

  final ChatId posterChatId;
  final int storyId;
  final int dateUnixSeconds;
  final TelegramStoryContentKind contentKind;
  final String caption;
  final bool isBeingPosted;
  final bool isBeingEdited;
  final bool isEdited;
  final bool isPostedToChatPage;
  final bool isVisibleOnlyForSelf;
  final bool canBeDeleted;
  final bool canBeEdited;
  final bool canBeReplied;
  final bool canSetPrivacySettings;
  final bool canTogglePostedToChatPage;
  final int? mediaFileId;
  final String? mediaLocalPath;
  final int? mediaThumbnailFileId;
  final String? mediaThumbnailLocalPath;
  final int viewCount;
  final int reactionCount;
  final String? chosenReactionType;
  final TelegramStoryPrivacy? privacy;
}

final class TelegramStoryInfo {
  const TelegramStoryInfo({
    required this.posterChatId,
    required this.storyId,
    required this.dateUnixSeconds,
    required this.isForCloseFriends,
    required this.isLive,
  });

  final ChatId posterChatId;
  final int storyId;
  final int dateUnixSeconds;
  final bool isForCloseFriends;
  final bool isLive;
}

final class TelegramStoryUpdate extends TelegramUpdate {
  final TelegramStory story;

  const TelegramStoryUpdate(this.story);
}

final class TelegramStoryDeletedUpdate extends TelegramUpdate {
  const TelegramStoryDeletedUpdate({
    required this.posterChatId,
    required this.storyId,
  });

  final ChatId posterChatId;
  final int storyId;
}
