import '../../features/chat/domain/chat_id.dart';

final class TelegramAccount {
  const TelegramAccount({required this.userId, required this.displayName});

  final int userId;
  final String displayName;
}

final class TelegramChatSummary {
  const TelegramChatSummary({
    required this.chatId,
    required this.title,
    required this.lastActivityUnixMilliseconds,
  });

  final ChatId chatId;
  final String title;
  final int lastActivityUnixMilliseconds;
}

final class TelegramSendReceipt {
  const TelegramSendReceipt({
    required this.chatId,
    required this.messageId,
    required this.idempotencyKey,
  });

  final ChatId chatId;
  final int messageId;
  final String idempotencyKey;
}

final class TelegramForwardReceipt {
  const TelegramForwardReceipt({
    required this.fromChatId,
    required this.sourceMessageId,
    required this.toChatId,
    required this.forwardedMessageId,
  });

  final ChatId fromChatId;
  final int sourceMessageId;
  final ChatId toChatId;
  final int forwardedMessageId;
}

enum TelegramSendReconciliationStatus { sent, confirmedNotSent, unknown }

final class TelegramSendReconciliation {
  const TelegramSendReconciliation.sent(this.receipt)
    : status = TelegramSendReconciliationStatus.sent;

  const TelegramSendReconciliation.confirmedNotSent()
    : status = TelegramSendReconciliationStatus.confirmedNotSent,
      receipt = null;

  const TelegramSendReconciliation.unknown()
    : status = TelegramSendReconciliationStatus.unknown,
      receipt = null;

  final TelegramSendReconciliationStatus status;
  final TelegramSendReceipt? receipt;
}

sealed class TelegramUpdate {
  const TelegramUpdate();
}

final class TelegramMessageUpdate extends TelegramUpdate {
  const TelegramMessageUpdate({
    required this.chatId,
    required this.messageId,
    required this.text,
    required this.isOutgoing,
    required this.delivery,
    this.status = TelegramMessageStatus.sent,
  });

  final ChatId chatId;
  final int messageId;
  final String text;
  final bool isOutgoing;
  final TelegramUpdateDelivery delivery;
  final TelegramMessageStatus status;
}

enum TelegramMessageStatus { sending, sent, failed, read }

final class TelegramMessageIdentityChangedUpdate extends TelegramUpdate {
  const TelegramMessageIdentityChangedUpdate({
    required this.chatId,
    required this.oldMessageId,
    required this.message,
  });

  final ChatId chatId;
  final int oldMessageId;
  final TelegramMessageUpdate message;
}

final class TelegramMessageStatusUpdate extends TelegramUpdate {
  const TelegramMessageStatusUpdate({
    required this.chatId,
    required this.messageId,
    required this.status,
  });

  final ChatId chatId;
  final int messageId;
  final TelegramMessageStatus status;
}

final class TelegramOutgoingReadUpdate extends TelegramUpdate {
  const TelegramOutgoingReadUpdate({
    required this.chatId,
    required this.lastReadMessageId,
  });

  final ChatId chatId;
  final int lastReadMessageId;
}

final class TelegramMessagesDeletedUpdate extends TelegramUpdate {
  const TelegramMessagesDeletedUpdate({
    required this.chatId,
    required this.messageIds,
    required this.isPermanent,
  });

  final ChatId chatId;
  final List<int> messageIds;
  final bool isPermanent;
}

/// Distinguishes a newly delivered update from history/reconnect hydration.
///
/// The native TDLib adapter is responsible for assigning this value from its
/// lifecycle boundary. Translation code must never infer "new" from message
/// IDs or timestamps because doing so can backfill history after reconnect.
enum TelegramUpdateDelivery { live, synchronized }

final class TelegramConnectionUpdate extends TelegramUpdate {
  const TelegramConnectionUpdate(this.state);

  final TelegramConnectionState state;
}

enum TelegramConnectionState { connecting, ready, offline, closed }

final class LocalTelegramDeletionResult {
  const LocalTelegramDeletionResult({
    required this.databaseDeleted,
    required this.encryptionKeyDeleted,
    required this.cacheDeleted,
  });

  final bool databaseDeleted;
  final bool encryptionKeyDeleted;
  final bool cacheDeleted;

  bool get isComplete =>
      databaseDeleted && encryptionKeyDeleted && cacheDeleted;
}
