import 'telegram_models.dart';

final class TelegramSticker {
  const TelegramSticker({
    required this.id,
    required this.setId,
    required this.emoji,
    required this.width,
    required this.height,
    required this.fileId,
    this.localPath,
    this.isAnimated = false,
    this.isVideo = false,
    this.isCustomEmoji = false,
  });

  final int id;
  final int setId;
  final String emoji;
  final int width;
  final int height;
  final int fileId;
  final String? localPath;
  final bool isAnimated;
  final bool isVideo;
  final bool isCustomEmoji;

  TelegramSticker copyWith({String? localPath}) => TelegramSticker(
    id: id,
    setId: setId,
    emoji: emoji,
    width: width,
    height: height,
    fileId: fileId,
    localPath: localPath ?? this.localPath,
    isAnimated: isAnimated,
    isVideo: isVideo,
    isCustomEmoji: isCustomEmoji,
  );
}

final class TelegramStickerSet {
  const TelegramStickerSet({
    required this.id,
    required this.title,
    required this.shortName,
    required this.stickers,
    this.isInstalled = false,
  });

  final int id;
  final String title;
  final String shortName;
  final List<TelegramSticker> stickers;
  final bool isInstalled;
}

final class TelegramCustomEmoji {
  const TelegramCustomEmoji({
    required this.customEmojiId,
    required this.sticker,
  });

  final String customEmojiId;
  final TelegramSticker sticker;
}

// Keeps the feature's public result tied to the same send lifecycle as text.
typedef TelegramStickerSendReceipt = TelegramSendReceipt;
