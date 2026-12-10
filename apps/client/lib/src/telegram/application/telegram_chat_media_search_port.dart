import '../domain/telegram_models.dart';

final class TelegramChatMediaPage {
  const TelegramChatMediaPage({required this.messages, this.nextFromMessageId});

  final List<TelegramMessageUpdate> messages;
  final int? nextFromMessageId;

  bool get hasMore => nextFromMessageId != null;
}

enum TelegramChatMediaFilter { all, photoAndVideo, files, links }

/// Loads media messages for a known Telegram chat through TDLib.
abstract interface class TelegramChatMediaSearchPort {
  Future<TelegramChatMediaPage> searchChatMediaPage(
    int chatId, {
    int limit,
    int fromMessageId,
    TelegramChatMediaFilter filter = TelegramChatMediaFilter.all,
  });
}
