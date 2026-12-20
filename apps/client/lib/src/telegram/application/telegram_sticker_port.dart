import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_sticker_models.dart';

abstract interface class TelegramStickerPort {
  Future<TelegramSticker?> loadGreetingSticker();

  Future<List<TelegramStickerSet>> loadInstalledStickerSets();

  Future<List<TelegramStickerSet>> searchStickerSets(String query);

  Future<TelegramStickerSet> getStickerSet(int setId);

  Future<TelegramStickerSendReceipt> sendSticker({
    required ChatId chatId,
    required TelegramSticker sticker,
    required String idempotencyKey,
  });

  Future<List<TelegramCustomEmoji>> loadCustomEmojiStickers(
    List<String> customEmojiIds,
  );
}
