import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

final class TelegramClientConfiguration {
  const TelegramClientConfiguration({
    required this.databaseDirectory,
    required this.filesDirectory,
    required this.databaseEncryptionKey,
  });

  final String databaseDirectory;
  final String filesDirectory;
  final List<int> databaseEncryptionKey;
}

final class TelegramSendOutcomeUnknown implements Exception {
  const TelegramSendOutcomeUnknown();
}

abstract interface class TelegramClientPort {
  Stream<TelegramUpdate> get updates;

  Future<void> start(TelegramClientConfiguration configuration);

  Future<TelegramAccount> getMe();

  Future<List<TelegramChatSummary>> loadPrivateChats({required int limit});

  /// Sends once. Any timeout/disconnect after possible submission MUST throw
  /// [TelegramSendOutcomeUnknown], never a generic retryable exception.
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
  });

  /// Resolves an uncertain send without transmitting the text again.
  /// `confirmedNotSent` is valid only after authoritative TDLib lookup.
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  });

  /// Stops this process without logging the Telegram account out.
  Future<void> close();

  /// Destructive unlink removes local TDLib state and reports each result.
  Future<LocalTelegramDeletionResult> destroyLocalSession();
}
