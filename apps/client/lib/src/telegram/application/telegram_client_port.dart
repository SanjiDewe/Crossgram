import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

final class TelegramClientConfiguration {
  const TelegramClientConfiguration({
    required this.apiId,
    required this.apiHash,
    required this.databaseDirectory,
    required this.filesDirectory,
    required this.databaseEncryptionKey,
    required this.systemLanguageCode,
    required this.deviceModel,
    required this.systemVersion,
    required this.applicationVersion,
    this.useTestDc = false,
    this.useSecretChats = false,
  });

  final int apiId;
  final String apiHash;
  final String databaseDirectory;
  final String filesDirectory;
  final List<int> databaseEncryptionKey;
  final String systemLanguageCode;
  final String deviceModel;
  final String systemVersion;
  final String applicationVersion;
  final bool useTestDc;

  /// Kept disabled until the secret-chat lifecycle and plaintext isolation
  /// gates are enabled by the application composition root.
  final bool useSecretChats;
}

final class TelegramSendOutcomeUnknown implements Exception {
  const TelegramSendOutcomeUnknown();
}

final class TelegramSendRejected implements Exception {
  const TelegramSendRejected(this.code);

  final int code;
}

abstract interface class TelegramClientPort {
  Stream<TelegramUpdate> get updates;

  Future<void> start(TelegramClientConfiguration configuration);

  Future<TelegramAccount> getMe();

  Future<List<TelegramChatSummary>> loadChats({required int limit});

  /// Sends once. Any timeout/disconnect after possible submission MUST throw
  /// [TelegramSendOutcomeUnknown], never a generic retryable exception.
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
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
