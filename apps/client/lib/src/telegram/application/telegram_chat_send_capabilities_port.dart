import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

/// Effective send controls for the signed-in Telegram user in one chat.
final class TelegramChatSendCapabilities {
  const TelegramChatSendCapabilities({
    required this.canSendText,
    required this.canSendPhoto,
    required this.canSendVideo,
    required this.canSendDocument,
    required this.canSendAudio,
    required this.canSendVoiceNote,
  });

  const TelegramChatSendCapabilities.allAllowed()
    : this(
        canSendText: true,
        canSendPhoto: true,
        canSendVideo: true,
        canSendDocument: true,
        canSendAudio: true,
        canSendVoiceNote: true,
      );

  final bool canSendText;
  final bool canSendPhoto;
  final bool canSendVideo;
  final bool canSendDocument;
  final bool canSendAudio;
  final bool canSendVoiceNote;

  bool get canSendAnyMedia =>
      canSendPhoto || canSendVideo || canSendDocument || canSendAudio;

  bool allows(TelegramMediaKind kind) => switch (kind) {
    TelegramMediaKind.photo => canSendPhoto,
    TelegramMediaKind.video => canSendVideo,
    TelegramMediaKind.document => canSendDocument,
    TelegramMediaKind.audio => canSendAudio,
    TelegramMediaKind.voiceNote => canSendVoiceNote,
    TelegramMediaKind.animation => false,
    TelegramMediaKind.sticker => false,
    TelegramMediaKind.contact => false,
    TelegramMediaKind.location => false,
  };
}

abstract interface class TelegramChatSendCapabilitiesPort {
  Future<TelegramChatSendCapabilities> getChatSendCapabilities(ChatId chatId);
}
