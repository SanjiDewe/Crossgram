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
    this.kind = TelegramChatKind.privateChat,
    this.isArchived = false,
    this.avatarFileId,
    this.avatarLocalPath,
    this.listOrder = 0,
    this.unreadCount = 0,
    this.isInChatList = true,
    this.lastMessageId,
    this.lastMessageText,
    this.lastMessageMediaKind,
    this.lastMessageUnsupported = false,
  });

  final ChatId chatId;
  final String title;
  final int lastActivityUnixMilliseconds;
  final TelegramChatKind kind;
  final bool isArchived;
  final int? avatarFileId;
  final String? avatarLocalPath;
  final int listOrder;
  final int unreadCount;
  final bool isInChatList;
  final int? lastMessageId;
  final String? lastMessageText;
  final TelegramMediaKind? lastMessageMediaKind;
  final bool lastMessageUnsupported;

  TelegramChatSummary copyWith({String? avatarLocalPath, int? unreadCount}) =>
      TelegramChatSummary(
        chatId: chatId,
        title: title,
        lastActivityUnixMilliseconds: lastActivityUnixMilliseconds,
        kind: kind,
        isArchived: isArchived,
        avatarFileId: avatarFileId,
        avatarLocalPath: avatarLocalPath ?? this.avatarLocalPath,
        listOrder: listOrder,
        unreadCount: unreadCount ?? this.unreadCount,
        isInChatList: isInChatList,
        lastMessageId: lastMessageId,
        lastMessageText: lastMessageText,
        lastMessageMediaKind: lastMessageMediaKind,
        lastMessageUnsupported: lastMessageUnsupported,
      );
}

/// The Telegram peer constructor returned by TDLib.
///
/// A supergroup whose TDLib `is_channel` flag is true is represented as a
/// channel, since Telegram exposes channels and supergroups through the same
/// underlying peer constructor.
enum TelegramChatKind { privateChat, basicGroup, supergroup, channel }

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

enum TelegramMediaKind { photo, video, document, audio, voiceNote, animation }

/// Metadata TDLib provides for a media attachment. File bytes stay in the
/// account's local TDLib storage and are never sent through Sanovabase.
final class TelegramMediaAttachment {
  const TelegramMediaAttachment({
    required this.kind,
    this.fileId,
    this.fileName,
    this.mimeType,
    this.fileSize,
    this.durationSeconds,
    this.width,
    this.height,
    this.localPath,
    this.isDownloading = false,
  });

  final TelegramMediaKind kind;
  final int? fileId;
  final String? fileName;
  final String? mimeType;
  final int? fileSize;
  final int? durationSeconds;
  final int? width;
  final int? height;
  final String? localPath;
  final bool isDownloading;

  TelegramMediaAttachment copyWith({String? localPath, bool? isDownloading}) =>
      TelegramMediaAttachment(
        kind: kind,
        fileId: fileId,
        fileName: fileName,
        mimeType: mimeType,
        fileSize: fileSize,
        durationSeconds: durationSeconds,
        width: width,
        height: height,
        localPath: localPath ?? this.localPath,
        isDownloading: isDownloading ?? this.isDownloading,
      );

  @override
  bool operator ==(Object other) =>
      other is TelegramMediaAttachment &&
      other.kind == kind &&
      other.fileId == fileId &&
      other.fileName == fileName &&
      other.mimeType == mimeType &&
      other.fileSize == fileSize &&
      other.durationSeconds == durationSeconds &&
      other.width == width &&
      other.height == height &&
      other.localPath == localPath &&
      other.isDownloading == isDownloading;

  @override
  int get hashCode => Object.hash(
    kind,
    fileId,
    fileName,
    mimeType,
    fileSize,
    durationSeconds,
    width,
    height,
    localPath,
    isDownloading,
  );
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

enum TelegramSenderKind { user, chat }

final class TelegramMessageSender {
  const TelegramMessageSender({
    required this.kind,
    required this.id,
    this.displayName,
  });

  final TelegramSenderKind kind;
  final int id;
  final String? displayName;

  TelegramMessageSender withDisplayName(String name) =>
      TelegramMessageSender(kind: kind, id: id, displayName: name);

  @override
  bool operator ==(Object other) =>
      other is TelegramMessageSender &&
      other.kind == kind &&
      other.id == id &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(kind, id, displayName);
}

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

final class TelegramChatSummaryUpdate extends TelegramUpdate {
  const TelegramChatSummaryUpdate(this.summary);

  final TelegramChatSummary summary;
}

final class TelegramIncomingNotificationUpdate extends TelegramUpdate {
  const TelegramIncomingNotificationUpdate({required this.notificationId});

  final int notificationId;
}

final class TelegramNotificationRemovedUpdate extends TelegramUpdate {
  const TelegramNotificationRemovedUpdate(this.notificationId);

  final int notificationId;
}

final class TelegramIncomingReadUpdate extends TelegramUpdate {
  const TelegramIncomingReadUpdate({
    required this.chatId,
    required this.lastReadInboxMessageId,
    required this.unreadCount,
  });

  final ChatId chatId;
  final int lastReadInboxMessageId;
  final int unreadCount;
}

final class TelegramChatPermissionsChangedUpdate extends TelegramUpdate {
  const TelegramChatPermissionsChangedUpdate(this.chatId);

  final ChatId chatId;
}

final class TelegramMessageUpdate extends TelegramUpdate {
  const TelegramMessageUpdate({
    required this.chatId,
    required this.messageId,
    required this.text,
    required this.isOutgoing,
    required this.delivery,
    this.media,
    this.unsupportedContentType,
    this.sender,
    this.status = TelegramMessageStatus.sent,
  });

  final ChatId chatId;
  final int messageId;
  final String text;
  final bool isOutgoing;
  final TelegramUpdateDelivery delivery;
  final TelegramMediaAttachment? media;
  final String? unsupportedContentType;
  final TelegramMessageSender? sender;
  final TelegramMessageStatus status;
}

final class TelegramSenderNameUpdate extends TelegramUpdate {
  const TelegramSenderNameUpdate({
    required this.kind,
    required this.id,
    required this.displayName,
  });

  final TelegramSenderKind kind;
  final int id;
  final String displayName;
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

final class TelegramLocalFileUpdate extends TelegramUpdate {
  const TelegramLocalFileUpdate({
    required this.fileId,
    required this.localPath,
    required this.isDownloadingCompleted,
    required this.isDownloadingActive,
  });

  final int fileId;
  final String localPath;
  final bool isDownloadingCompleted;
  final bool isDownloadingActive;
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
