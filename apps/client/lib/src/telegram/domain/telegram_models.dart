import '../../features/chat/domain/chat_id.dart';
import 'telegram_sticker_models.dart';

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
    this.isPinned = false,
    this.isMarkedUnread = false,
    this.isMuted = false,
    this.avatarFileId,
    this.avatarLocalPath,
    this.listOrder = 0,
    this.unreadCount = 0,
    this.isInChatList = true,
    this.lastMessageId,
    this.lastMessageText,
    this.lastMessageMediaKind,
    this.lastMessageUnsupported = false,
    this.draftText,
    this.isSavedMessages = false,
    this.peerUserId,
    this.memberCount,
    this.chatTheme,
    this.background,
  });

  final ChatId chatId;
  final String title;
  final int lastActivityUnixMilliseconds;
  final TelegramChatKind kind;
  final bool isArchived;
  final bool isPinned;
  final bool isMarkedUnread;
  final bool isMuted;
  final int? avatarFileId;
  final String? avatarLocalPath;
  final int listOrder;
  final int unreadCount;
  final bool isInChatList;
  final int? lastMessageId;
  final String? lastMessageText;
  final TelegramMediaKind? lastMessageMediaKind;
  final bool lastMessageUnsupported;
  final String? draftText;
  final bool isSavedMessages;
  final int? peerUserId;
  final int? memberCount;
  final TelegramChatTheme? chatTheme;
  final TelegramThemeBackground? background;

  TelegramChatSummary copyWith({
    String? avatarLocalPath,
    int? unreadCount,
    int? memberCount,
    String? draftText,
    TelegramThemeBackground? background,
  }) => TelegramChatSummary(
    chatId: chatId,
    title: title,
    lastActivityUnixMilliseconds: lastActivityUnixMilliseconds,
    kind: kind,
    isArchived: isArchived,
    isPinned: isPinned,
    isMarkedUnread: isMarkedUnread,
    isMuted: isMuted,
    avatarFileId: avatarFileId,
    avatarLocalPath: avatarLocalPath ?? this.avatarLocalPath,
    listOrder: listOrder,
    unreadCount: unreadCount ?? this.unreadCount,
    isInChatList: isInChatList,
    lastMessageId: lastMessageId,
    lastMessageText: lastMessageText,
    lastMessageMediaKind: lastMessageMediaKind,
    lastMessageUnsupported: lastMessageUnsupported,
    draftText: draftText ?? this.draftText,
    isSavedMessages: isSavedMessages,
    peerUserId: peerUserId,
    memberCount: memberCount ?? this.memberCount,
    chatTheme: chatTheme,
    background: background ?? this.background,
  );
}

/// Telegram's chat theme payload, kept independent from Flutter rendering.
final class TelegramChatTheme {
  const TelegramChatTheme({required this.name, this.light, this.dark});

  final String name;
  final TelegramThemeSettings? light;
  final TelegramThemeSettings? dark;
}

final class TelegramThemeSettings {
  const TelegramThemeSettings({
    this.accentColor,
    this.outgoingMessageAccentColor,
    this.background,
  });

  /// Telegram ARGB color. Theme colors are RGB in some TDLib objects.
  final int? accentColor;
  final int? outgoingMessageAccentColor;
  final TelegramThemeBackground? background;
}

final class TelegramThemeBackground {
  const TelegramThemeBackground({
    required this.kind,
    required this.colors,
    this.rotation = 0,
    this.isInverted = false,
    this.fileId,
    this.localPath,
  });

  final String kind;
  final List<int> colors;
  final int rotation;
  final bool isInverted;
  final int? fileId;
  final String? localPath;

  TelegramThemeBackground copyWith({String? localPath}) =>
      TelegramThemeBackground(
        kind: kind,
        colors: colors,
        rotation: rotation,
        isInverted: isInverted,
        fileId: fileId,
        localPath: localPath ?? this.localPath,
      );
}

final class TelegramChatDraftUpdate extends TelegramUpdate {
  const TelegramChatDraftUpdate({required this.chatId, required this.text});

  final ChatId chatId;
  final String text;
}

final class TelegramChatFolder {
  const TelegramChatFolder({
    required this.id,
    required this.name,
    required this.iconName,
  });

  final int id;
  final String name;
  final String iconName;
}

/// The Telegram peer constructor returned by TDLib.
///
/// A supergroup whose TDLib `is_channel` flag is true is represented as a
/// channel, since Telegram exposes channels and supergroups through the same
/// underlying peer constructor.
enum TelegramChatKind {
  privateChat,
  secretChat,
  basicGroup,
  supergroup,
  channel,
}

enum TelegramUserPresenceKind {
  online,
  offline,
  recently,
  lastWeek,
  lastMonth,
  empty,
}

final class TelegramUserPresence {
  const TelegramUserPresence(this.kind, {this.lastSeenUnixSeconds});

  final TelegramUserPresenceKind kind;
  final int? lastSeenUnixSeconds;
}

enum TelegramPeerProfileKind { user, basicGroup, supergroup, channel }

final class TelegramPeerProfile {
  const TelegramPeerProfile({
    required this.title,
    required this.kind,
    this.peerId,
    this.username,
    this.phoneNumber,
    this.description,
    this.avatarLocalPath,
    this.presence,
    this.memberCount,
  });

  final int? peerId;
  final String title;
  final TelegramPeerProfileKind kind;
  final String? username;
  final String? phoneNumber;
  final String? description;
  final String? avatarLocalPath;
  final TelegramUserPresence? presence;
  final int? memberCount;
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

enum TelegramMediaKind {
  photo,
  video,
  document,
  audio,
  voiceNote,
  animation,
  sticker,
  contact,
  location,
}

final class TelegramPollOption {
  const TelegramPollOption({
    required this.id,
    required this.text,
    required this.voterCount,
    required this.votePercentage,
    required this.isChosen,
    required this.isBeingChosen,
  });

  final String id;
  final String text;
  final int voterCount;
  final int votePercentage;
  final bool isChosen;
  final bool isBeingChosen;
}

final class TelegramPoll {
  const TelegramPoll({
    required this.id,
    required this.question,
    required this.options,
    required this.totalVoterCount,
    required this.isAnonymous,
    required this.allowsMultipleAnswers,
    required this.allowsRevoting,
    required this.canSeeResults,
    required this.isClosed,
    this.isQuiz = false,
    this.correctOptionIds = const [],
    this.explanation,
  });

  final int id;
  final String question;
  final List<TelegramPollOption> options;
  final int totalVoterCount;
  final bool isAnonymous;
  final bool allowsMultipleAnswers;
  final bool allowsRevoting;
  final bool canSeeResults;
  final bool isClosed;
  final bool isQuiz;
  final List<int> correctOptionIds;
  final String? explanation;
}

enum TelegramCallState {
  empty,
  pending,
  exchangingKey,
  ready,
  hangingUp,
  discarded,
  error,
  unknown,
}

enum TelegramCallAvailability { allowed, restricted, unknown }

enum TelegramCallServerKind { telegramReflector, webrtc, unknown }

final class TelegramCallProtocol {
  const TelegramCallProtocol({
    required this.udpP2p,
    required this.udpReflector,
    required this.minLayer,
    required this.maxLayer,
    required this.libraryVersions,
  });

  final bool udpP2p;
  final bool udpReflector;
  final int minLayer;
  final int maxLayer;
  final List<String> libraryVersions;
}

final class TelegramCallServer {
  const TelegramCallServer({
    required this.id,
    required this.ipAddress,
    required this.ipv6Address,
    required this.port,
    required this.kind,
    this.peerTag,
    this.isTcp = false,
    this.username,
    this.password,
    this.supportsTurn = false,
    this.supportsStun = false,
  });

  final int id;
  final String ipAddress;
  final String ipv6Address;
  final int port;
  final TelegramCallServerKind kind;
  final List<int>? peerTag;
  final bool isTcp;
  final String? username;
  final String? password;
  final bool supportsTurn;
  final bool supportsStun;
}

final class TelegramCall {
  const TelegramCall({
    required this.id,
    required this.uniqueId,
    required this.userId,
    required this.isOutgoing,
    required this.isVideo,
    required this.state,
    this.protocol,
    this.servers = const [],
    this.encryptionKey = const [],
    this.emojis = const [],
    this.allowP2p = false,
    this.isGroupCallSupported = false,
    this.customParameters,
  });

  final int id;
  final int uniqueId;
  final int userId;
  final bool isOutgoing;
  final bool isVideo;
  final TelegramCallState state;
  final TelegramCallProtocol? protocol;
  final List<TelegramCallServer> servers;
  final List<int> encryptionKey;
  final List<String> emojis;
  final bool allowP2p;
  final bool isGroupCallSupported;
  final String? customParameters;
}

final class TelegramCallUpdate extends TelegramUpdate {
  const TelegramCallUpdate(this.call);

  final TelegramCall call;
}

final class TelegramCallSignalingUpdate extends TelegramUpdate {
  const TelegramCallSignalingUpdate({required this.callId, required this.data});

  final int callId;
  final List<int> data;
}

enum TelegramInlineButtonKind { callback, url, webApp }

final class TelegramInlineButton {
  const TelegramInlineButton({
    required this.text,
    required this.kind,
    this.data,
    this.url,
  });

  final String text;
  final TelegramInlineButtonKind kind;
  final List<int>? data;
  final String? url;
}

final class TelegramReplyMarkup {
  const TelegramReplyMarkup({required this.rows});

  final List<List<TelegramInlineButton>> rows;
}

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
    this.thumbnailFileId,
    this.thumbnailLocalPath,
    this.isDownloading = false,
    this.downloadProgressPercent,
    this.isUploading = false,
    this.uploadProgressPercent,
    this.stickerEmoji,
    this.stickerSetId,
    this.isCustomEmoji = false,
    this.contactName,
    this.contactPhoneNumber,
    this.latitude,
    this.longitude,
    this.locationTitle,
    this.locationAddress,
    this.isLiveLocation = false,
    this.locationExpiresIn,
    this.invoiceTitle,
    this.invoiceDescription,
    this.invoiceCurrency,
    this.invoiceTotalAmount,
    this.paidMediaCount,
    this.webPageUrl,
    this.webPageSiteName,
    this.webPageTitle,
    this.webPageDescription,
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
  final int? thumbnailFileId;
  final String? thumbnailLocalPath;
  final bool isDownloading;
  final int? downloadProgressPercent;
  final bool isUploading;
  final int? uploadProgressPercent;
  final String? stickerEmoji;
  final int? stickerSetId;
  final bool isCustomEmoji;
  final String? contactName;
  final String? contactPhoneNumber;
  final double? latitude;
  final double? longitude;
  final String? locationTitle;
  final String? locationAddress;
  final bool isLiveLocation;
  final int? locationExpiresIn;
  final String? invoiceTitle;
  final String? invoiceDescription;
  final String? invoiceCurrency;
  final int? invoiceTotalAmount;
  final int? paidMediaCount;
  final String? webPageUrl;
  final String? webPageSiteName;
  final String? webPageTitle;
  final String? webPageDescription;

  TelegramMediaAttachment copyWith({
    String? localPath,
    String? thumbnailLocalPath,
    bool? isDownloading,
    int? downloadProgressPercent,
    bool? isUploading,
    int? uploadProgressPercent,
    String? stickerEmoji,
    int? stickerSetId,
    bool? isCustomEmoji,
    String? contactName,
    String? contactPhoneNumber,
    double? latitude,
    double? longitude,
    String? locationTitle,
    String? locationAddress,
    bool? isLiveLocation,
    int? locationExpiresIn,
    String? invoiceTitle,
    String? invoiceDescription,
    String? invoiceCurrency,
    int? invoiceTotalAmount,
    int? paidMediaCount,
    String? webPageUrl,
    String? webPageSiteName,
    String? webPageTitle,
    String? webPageDescription,
  }) => TelegramMediaAttachment(
    kind: kind,
    fileId: fileId,
    fileName: fileName,
    mimeType: mimeType,
    fileSize: fileSize,
    durationSeconds: durationSeconds,
    width: width,
    height: height,
    localPath: localPath ?? this.localPath,
    thumbnailFileId: thumbnailFileId,
    thumbnailLocalPath: thumbnailLocalPath ?? this.thumbnailLocalPath,
    isDownloading: isDownloading ?? this.isDownloading,
    downloadProgressPercent:
        downloadProgressPercent ?? this.downloadProgressPercent,
    isUploading: isUploading ?? this.isUploading,
    uploadProgressPercent: uploadProgressPercent ?? this.uploadProgressPercent,
    stickerEmoji: stickerEmoji ?? this.stickerEmoji,
    stickerSetId: stickerSetId ?? this.stickerSetId,
    isCustomEmoji: isCustomEmoji ?? this.isCustomEmoji,
    contactName: contactName ?? this.contactName,
    contactPhoneNumber: contactPhoneNumber ?? this.contactPhoneNumber,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    locationTitle: locationTitle ?? this.locationTitle,
    locationAddress: locationAddress ?? this.locationAddress,
    isLiveLocation: isLiveLocation ?? this.isLiveLocation,
    locationExpiresIn: locationExpiresIn ?? this.locationExpiresIn,
    invoiceTitle: invoiceTitle ?? this.invoiceTitle,
    invoiceDescription: invoiceDescription ?? this.invoiceDescription,
    invoiceCurrency: invoiceCurrency ?? this.invoiceCurrency,
    invoiceTotalAmount: invoiceTotalAmount ?? this.invoiceTotalAmount,
    paidMediaCount: paidMediaCount ?? this.paidMediaCount,
    webPageUrl: webPageUrl ?? this.webPageUrl,
    webPageSiteName: webPageSiteName ?? this.webPageSiteName,
    webPageTitle: webPageTitle ?? this.webPageTitle,
    webPageDescription: webPageDescription ?? this.webPageDescription,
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
      other.thumbnailFileId == thumbnailFileId &&
      other.thumbnailLocalPath == thumbnailLocalPath &&
      other.isDownloading == isDownloading &&
      other.downloadProgressPercent == downloadProgressPercent &&
      other.isUploading == isUploading &&
      other.uploadProgressPercent == uploadProgressPercent &&
      other.stickerEmoji == stickerEmoji &&
      other.stickerSetId == stickerSetId &&
      other.isCustomEmoji == isCustomEmoji &&
      other.contactName == contactName &&
      other.contactPhoneNumber == contactPhoneNumber &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.locationTitle == locationTitle &&
      other.locationAddress == locationAddress &&
      other.isLiveLocation == isLiveLocation &&
      other.locationExpiresIn == locationExpiresIn &&
      other.invoiceTitle == invoiceTitle &&
      other.invoiceDescription == invoiceDescription &&
      other.invoiceCurrency == invoiceCurrency &&
      other.invoiceTotalAmount == invoiceTotalAmount &&
      other.paidMediaCount == paidMediaCount;

  @override
  int get hashCode => Object.hashAll([
    kind,
    fileId,
    fileName,
    mimeType,
    fileSize,
    durationSeconds,
    width,
    height,
    localPath,
    thumbnailFileId,
    thumbnailLocalPath,
    isDownloading,
    downloadProgressPercent,
    isUploading,
    uploadProgressPercent,
    stickerEmoji,
    stickerSetId,
    isCustomEmoji,
    contactName,
    contactPhoneNumber,
    latitude,
    longitude,
    locationTitle,
    locationAddress,
    isLiveLocation,
    locationExpiresIn,
    invoiceTitle,
    invoiceDescription,
    invoiceCurrency,
    invoiceTotalAmount,
    paidMediaCount,
  ]);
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

enum TelegramChatActivityKind {
  typing,
  recordingVoiceNote,
  uploadingPhoto,
  uploadingVideo,
  uploadingDocument,
  choosingSticker,
}

final class TelegramChatActivityUpdate extends TelegramUpdate {
  const TelegramChatActivityUpdate({required this.chatId, this.activity});

  final ChatId chatId;
  final TelegramChatActivityKind? activity;
}

enum TelegramMessageReactionKind { emoji, customEmoji }

/// A reaction currently attached to a Telegram message.
///
/// [value] is the emoji for a standard reaction or the custom emoji document
/// identifier for a custom reaction. The adapter keeps the TDLib constructor
/// kind so the UI never treats an unsupported custom reaction as a normal
/// emoji.
final class TelegramMessageReaction {
  const TelegramMessageReaction({
    required this.kind,
    required this.value,
    required this.totalCount,
    required this.isChosen,
  });

  final TelegramMessageReactionKind kind;
  final String value;
  final int totalCount;
  final bool isChosen;

  TelegramMessageReaction copyWith({int? totalCount, bool? isChosen}) =>
      TelegramMessageReaction(
        kind: kind,
        value: value,
        totalCount: totalCount ?? this.totalCount,
        isChosen: isChosen ?? this.isChosen,
      );

  @override
  bool operator ==(Object other) =>
      other is TelegramMessageReaction &&
      other.kind == kind &&
      other.value == value &&
      other.totalCount == totalCount &&
      other.isChosen == isChosen;

  @override
  int get hashCode => Object.hash(kind, value, totalCount, isChosen);
}

/// A reaction the current account is allowed to use. Custom reactions are
/// exposed only when TDLib provides their constructor; rendering support can
/// then decide how to present them.
final class TelegramAvailableReaction {
  const TelegramAvailableReaction({required this.kind, required this.value});

  final TelegramMessageReactionKind kind;
  final String value;

  @override
  bool operator ==(Object other) =>
      other is TelegramAvailableReaction &&
      other.kind == kind &&
      other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);
}

enum TelegramTextEntityKind {
  bold,
  italic,
  underline,
  strikethrough,
  spoiler,
  code,
  pre,
  url,
  textUrl,
  email,
  phoneNumber,
  mention,
  mentionName,
  hashtag,
  cashtag,
  botCommand,
  bankCard,
  customEmoji,
  unknown,
}

/// A formatting or semantic range supplied by TDLib. Offsets and lengths use
/// UTF-16 code units, matching Dart string indexing and TDLib's API.
final class TelegramTextEntity {
  const TelegramTextEntity({
    required this.offset,
    required this.length,
    required this.kind,
    required this.typeName,
    this.argument,
  });

  final int offset;
  final int length;
  final TelegramTextEntityKind kind;
  final String typeName;

  /// Constructor-specific payload: URL, mention user ID, pre language, or
  /// custom emoji ID. The type name identifies how to interpret it.
  final String? argument;

  @override
  bool operator ==(Object other) =>
      other is TelegramTextEntity &&
      other.offset == offset &&
      other.length == length &&
      other.kind == kind &&
      other.typeName == typeName &&
      other.argument == argument;

  @override
  int get hashCode => Object.hash(offset, length, kind, typeName, argument);
}

final class TelegramMessageSender {
  const TelegramMessageSender({
    required this.kind,
    required this.id,
    this.displayName,
    this.avatarLocalPath,
  });

  final TelegramSenderKind kind;
  final int id;
  final String? displayName;
  final String? avatarLocalPath;

  TelegramMessageSender withDisplayName(String name) => TelegramMessageSender(
    kind: kind,
    id: id,
    displayName: name,
    avatarLocalPath: avatarLocalPath,
  );

  TelegramMessageSender withProfile({
    String? displayName,
    String? avatarLocalPath,
  }) => TelegramMessageSender(
    kind: kind,
    id: id,
    displayName: displayName ?? this.displayName,
    avatarLocalPath: avatarLocalPath ?? this.avatarLocalPath,
  );

  @override
  bool operator ==(Object other) =>
      other is TelegramMessageSender &&
      other.kind == kind &&
      other.id == id &&
      other.displayName == displayName &&
      other.avatarLocalPath == avatarLocalPath;

  @override
  int get hashCode => Object.hash(kind, id, displayName, avatarLocalPath);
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

abstract class TelegramUpdate {
  const TelegramUpdate();
}

final class TelegramGreetingStickerUpdate extends TelegramUpdate {
  const TelegramGreetingStickerUpdate(this.sticker);

  final TelegramSticker sticker;
}

final class TelegramChatSummaryUpdate extends TelegramUpdate {
  const TelegramChatSummaryUpdate(this.summary);

  final TelegramChatSummary summary;
}

final class TelegramChatFoldersUpdate extends TelegramUpdate {
  const TelegramChatFoldersUpdate(this.folders);

  final List<TelegramChatFolder> folders;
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
    this.entities = const [],
    this.unsupportedContentType,
    this.sender,
    this.dateUnixSeconds,
    this.status = TelegramMessageStatus.sent,
    this.mediaAlbumId,
    this.canRetry = false,
    this.reactions = const [],
    this.isPinned,
    this.replyToMessageId,
    this.poll,
    this.replyMarkup,
    this.serviceMessage,
    this.messageThreadId,
    this.isSecretChat = false,
  });

  final ChatId chatId;
  final int messageId;
  final String text;
  final bool isOutgoing;
  final TelegramUpdateDelivery delivery;
  final TelegramMediaAttachment? media;
  final List<TelegramTextEntity> entities;
  final String? unsupportedContentType;
  final TelegramMessageSender? sender;

  /// Unix timestamp supplied by TDLib for the message's server date.
  final int? dateUnixSeconds;
  final TelegramMessageStatus status;
  final int? mediaAlbumId;
  final bool canRetry;
  final List<TelegramMessageReaction> reactions;
  final bool? isPinned;
  final int? replyToMessageId;
  final TelegramPoll? poll;
  final TelegramReplyMarkup? replyMarkup;
  final TelegramServiceMessage? serviceMessage;
  final int? messageThreadId;

  /// True only when TDLib identifies the containing chat as a secret chat.
  /// Secret messages must never enter translation or backend pipelines.
  final bool isSecretChat;

  TelegramMessageUpdate copyWith({bool? isPinned}) => TelegramMessageUpdate(
    chatId: chatId,
    messageId: messageId,
    text: text,
    isOutgoing: isOutgoing,
    delivery: delivery,
    media: media,
    entities: entities,
    unsupportedContentType: unsupportedContentType,
    sender: sender,
    dateUnixSeconds: dateUnixSeconds,
    status: status,
    mediaAlbumId: mediaAlbumId,
    canRetry: canRetry,
    reactions: reactions,
    isPinned: isPinned ?? this.isPinned,
    replyToMessageId: replyToMessageId,
    poll: poll,
    replyMarkup: replyMarkup,
    serviceMessage: serviceMessage,
    messageThreadId: messageThreadId,
    isSecretChat: isSecretChat,
  );
}

final class TelegramScheduledMessage {
  const TelegramScheduledMessage({
    required this.message,
    this.scheduledAt,
    this.sendWhenOnline = false,
  });

  final TelegramMessageUpdate message;
  final DateTime? scheduledAt;
  final bool sendWhenOnline;
}

enum TelegramServiceMessageKind {
  joinedByInviteLink,
  joinedByRequest,
  screenshotTaken,
  contactRegistered,
  call,
  groupCall,
  videoChatScheduled,
  videoChatStarted,
  videoChatEnded,
  chatEvent,
}

final class TelegramServiceMessage {
  const TelegramServiceMessage({
    required this.kind,
    required this.isCurrentUser,
    this.text,
  });

  final TelegramServiceMessageKind kind;
  final bool isCurrentUser;
  final String? text;
}

final class TelegramPollUpdate extends TelegramUpdate {
  const TelegramPollUpdate(this.poll);

  final TelegramPoll poll;
}

final class TelegramCallbackQueryUpdate extends TelegramUpdate {
  const TelegramCallbackQueryUpdate({
    required this.id,
    required this.chatId,
    required this.messageId,
    required this.data,
  });

  final int id;
  final ChatId chatId;
  final int messageId;
  final List<int> data;
}

final class TelegramMessagePinnedUpdate extends TelegramUpdate {
  const TelegramMessagePinnedUpdate({
    required this.chatId,
    required this.messageId,
    required this.isPinned,
  });

  final ChatId chatId;
  final int messageId;
  final bool isPinned;
}

final class TelegramMessageReactionsUpdate extends TelegramUpdate {
  const TelegramMessageReactionsUpdate({
    required this.chatId,
    required this.messageId,
    required this.reactions,
  });

  final ChatId chatId;
  final int messageId;
  final List<TelegramMessageReaction> reactions;
}

final class TelegramSenderNameUpdate extends TelegramUpdate {
  const TelegramSenderNameUpdate({
    required this.kind,
    required this.id,
    required this.displayName,
    this.avatarLocalPath,
  });

  final TelegramSenderKind kind;
  final int id;
  final String displayName;
  final String? avatarLocalPath;
}

final class TelegramUserPresenceUpdate extends TelegramUpdate {
  const TelegramUserPresenceUpdate({
    required this.userId,
    required this.presence,
  });

  final int userId;
  final TelegramUserPresence presence;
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
    this.canRetry = false,
  });

  final ChatId chatId;
  final int messageId;
  final TelegramMessageStatus status;
  final bool canRetry;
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
    this.downloadProgressPercent,
    this.isUploadingActive = false,
    this.uploadProgressPercent,
  });

  final int fileId;
  final String localPath;
  final bool isDownloadingCompleted;
  final bool isDownloadingActive;
  final int? downloadProgressPercent;
  final bool isUploadingActive;
  final int? uploadProgressPercent;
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
