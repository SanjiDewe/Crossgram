import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

final class TelegramOutgoingMedia {
  const TelegramOutgoingMedia({
    required this.path,
    required this.fileName,
    required this.mimeType,
    required this.kind,
    this.caption = '',
    this.durationSeconds,
  });

  final String path;
  final String fileName;
  final String mimeType;
  final TelegramMediaKind kind;
  final String caption;
  final int? durationSeconds;
}

abstract interface class TelegramMediaPort {
  Future<void> downloadFile(int fileId);

  Future<TelegramSendReceipt> sendMedia({
    required ChatId chatId,
    required TelegramOutgoingMedia media,
    required String idempotencyKey,
  });
}
