import '../../features/chat/domain/chat_id.dart';

/// TDLib can retry a failed message only when its failed sending state says
/// that retry is supported. The caller must respect that flag before invoking.
abstract interface class TelegramMessageRetryPort {
  Future<void> retryFailedMessage({
    required ChatId chatId,
    required int messageId,
  });
}
