import '../../features/chat/domain/chat_id.dart';

/// Current per-message actions reported by TDLib. Telegram remains the final
/// authority when an action is actually submitted.
final class TelegramMessageCapabilities {
  const TelegramMessageCapabilities({
    required this.canReply,
    required this.canCopy,
    required this.canEdit,
    required this.canForward,
    required this.canDeleteForSelf,
    required this.canDeleteForEveryone,
    this.canPin = false,
    this.canUnpin = false,
  });

  final bool canReply;
  final bool canCopy;
  final bool canEdit;
  final bool canForward;
  final bool canDeleteForSelf;
  final bool canDeleteForEveryone;
  final bool canPin;
  final bool canUnpin;
}

abstract interface class TelegramMessageCapabilitiesPort {
  Future<TelegramMessageCapabilities> getMessageCapabilities({
    required ChatId chatId,
    required int messageId,
  });
}
