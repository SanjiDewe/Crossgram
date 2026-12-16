import '../domain/chat_id.dart';
import '../../../telegram/domain/telegram_models.dart';

final class MessageIdentity {
  const MessageIdentity({required this.chatId, required this.messageId});

  final ChatId chatId;
  final int messageId;

  @override
  bool operator ==(Object other) =>
      other is MessageIdentity &&
      other.chatId == chatId &&
      other.messageId == messageId;

  @override
  int get hashCode => Object.hash(chatId, messageId);
}

enum LocalTranslationPhase { none, translating, translated, cancelled, failed }

final class LocalMessageState {
  const LocalMessageState({
    required this.identity,
    required this.originalText,
    required this.isOutgoing,
    required this.delivery,
    this.translationPhase = LocalTranslationPhase.none,
    this.translatedText,
    this.translationRequestKey,
    this.translationError,
    this.media,
    this.entities = const [],
    this.unsupportedContentType,
    this.sender,
    this.dateUnixSeconds,
    this.status = TelegramMessageStatus.sent,
    this.mediaAlbumId,
    this.canRetry = false,
    this.reactions = const [],
    this.isPinned = false,
    this.replyToMessageId,
    this.poll,
    this.replyMarkup,
    this.serviceMessage,
    this.messageThreadId,
  });

  final MessageIdentity identity;
  final String originalText;
  final bool isOutgoing;
  final TelegramUpdateDelivery delivery;
  final LocalTranslationPhase translationPhase;
  final String? translatedText;
  final String? translationRequestKey;
  final String? translationError;
  final TelegramMediaAttachment? media;
  final List<TelegramTextEntity> entities;
  final String? unsupportedContentType;
  final TelegramMessageSender? sender;
  final int? dateUnixSeconds;
  final TelegramMessageStatus status;
  final int? mediaAlbumId;
  final bool canRetry;
  final List<TelegramMessageReaction> reactions;
  final bool isPinned;
  final int? replyToMessageId;
  final TelegramPoll? poll;
  final TelegramReplyMarkup? replyMarkup;
  final TelegramServiceMessage? serviceMessage;
  final int? messageThreadId;

  LocalMessageState copyWith({
    String? originalText,
    TelegramUpdateDelivery? delivery,
    LocalTranslationPhase? translationPhase,
    String? translatedText,
    bool clearTranslatedText = false,
    String? translationRequestKey,
    bool clearRequestKey = false,
    String? translationError,
    bool clearError = false,
    TelegramMediaAttachment? media,
    List<TelegramTextEntity>? entities,
    String? unsupportedContentType,
    TelegramMessageSender? sender,
    int? dateUnixSeconds,
    bool clearUnsupportedContentType = false,
    bool clearMedia = false,
    TelegramMessageStatus? status,
    int? mediaAlbumId,
    bool? canRetry,
    List<TelegramMessageReaction>? reactions,
    bool? isPinned,
    int? replyToMessageId,
    TelegramPoll? poll,
    TelegramReplyMarkup? replyMarkup,
    TelegramServiceMessage? serviceMessage,
    int? messageThreadId,
  }) {
    return LocalMessageState(
      identity: identity,
      originalText: originalText ?? this.originalText,
      isOutgoing: isOutgoing,
      delivery: delivery ?? this.delivery,
      translationPhase: translationPhase ?? this.translationPhase,
      translatedText: clearTranslatedText
          ? null
          : translatedText ?? this.translatedText,
      translationRequestKey: clearRequestKey
          ? null
          : translationRequestKey ?? this.translationRequestKey,
      translationError: clearError
          ? null
          : translationError ?? this.translationError,
      media: clearMedia ? null : media ?? this.media,
      entities: entities ?? this.entities,
      unsupportedContentType: clearUnsupportedContentType
          ? null
          : unsupportedContentType ?? this.unsupportedContentType,
      sender: sender ?? this.sender,
      dateUnixSeconds: dateUnixSeconds ?? this.dateUnixSeconds,
      status: status ?? this.status,
      mediaAlbumId: mediaAlbumId ?? this.mediaAlbumId,
      canRetry: canRetry ?? this.canRetry,
      reactions: reactions ?? this.reactions,
      isPinned: isPinned ?? this.isPinned,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      poll: poll ?? this.poll,
      replyMarkup: replyMarkup ?? this.replyMarkup,
      serviceMessage: serviceMessage ?? this.serviceMessage,
      messageThreadId: messageThreadId ?? this.messageThreadId,
    );
  }
}

final class MessageReduction {
  const MessageReduction({required this.message, required this.inserted});

  final LocalMessageState message;
  final bool inserted;
}

/// Idempotent local projection keyed by Telegram chat and message identity.
final class ChatMessageReducer {
  final Map<MessageIdentity, LocalMessageState> _messages = {};
  final Set<MessageIdentity> _deletedMessages = {};

  Iterable<LocalMessageState> get messages => _messages.values;

  LocalMessageState? message(MessageIdentity identity) => _messages[identity];

  List<LocalMessageState> messagesFor(ChatId chatId) {
    final result = _messages.values
        .where((message) => message.identity.chatId == chatId)
        .toList(growable: false);
    result.sort((left, right) {
      final leftId = left.identity.messageId;
      final rightId = right.identity.messageId;
      if (leftId < 0 || rightId < 0) {
        if (leftId < 0 && rightId < 0) return 0;
        return leftId < 0 ? 1 : -1;
      }
      return leftId.compareTo(rightId);
    });
    return List<LocalMessageState>.unmodifiable(result);
  }

  /// Merges history without allowing a late page to overwrite newer live state
  /// or resurrect a message TDLib has already reported deleted.
  bool applyHistory(TelegramMessageUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    if (_deletedMessages.contains(identity) ||
        _messages[identity]?.delivery == TelegramUpdateDelivery.live) {
      return false;
    }
    apply(update);
    return true;
  }

  MessageReduction apply(TelegramMessageUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    final existing = _messages[identity];
    if (existing?.delivery == TelegramUpdateDelivery.live &&
        update.delivery == TelegramUpdateDelivery.synchronized) {
      return MessageReduction(message: existing!, inserted: false);
    }
    if (existing == null) {
      final inserted = LocalMessageState(
        identity: identity,
        originalText: update.text,
        isOutgoing: update.isOutgoing,
        delivery: update.delivery,
        media: update.media,
        entities: update.entities,
        unsupportedContentType: update.unsupportedContentType,
        sender: update.sender,
        dateUnixSeconds: update.dateUnixSeconds,
        status: update.status,
        mediaAlbumId: update.mediaAlbumId,
        canRetry: update.canRetry,
        reactions: update.reactions,
        isPinned: update.isPinned ?? false,
        replyToMessageId: update.replyToMessageId,
        poll: update.poll,
        replyMarkup: update.replyMarkup,
        serviceMessage: update.serviceMessage,
        messageThreadId: update.messageThreadId,
      );
      _messages[identity] = inserted;
      return MessageReduction(message: inserted, inserted: true);
    }

    // Exact replay is a no-op. If Telegram reports an edited text, invalidate
    // the old local translation but keep the same single message identity.
    final contentUnchanged =
        existing.originalText == update.text &&
        existing.media == update.media &&
        existing.unsupportedContentType == update.unsupportedContentType &&
        existing.poll == update.poll &&
        existing.replyMarkup == update.replyMarkup;
    if (contentUnchanged) {
      if ((update.sender == null || existing.sender == update.sender) &&
          (update.mediaAlbumId == null ||
              existing.mediaAlbumId == update.mediaAlbumId) &&
          (update.dateUnixSeconds == null ||
              existing.dateUnixSeconds == update.dateUnixSeconds) &&
          _sameEntities(existing.entities, update.entities) &&
          (update.reactions.isEmpty ||
              _sameReactions(existing.reactions, update.reactions))) {
        return MessageReduction(message: existing, inserted: false);
      }
      final withMetadata = existing.copyWith(
        sender: update.sender,
        entities: update.entities,
        mediaAlbumId: update.mediaAlbumId,
        dateUnixSeconds: update.dateUnixSeconds,
        reactions: update.reactions.isEmpty
            ? existing.reactions
            : update.reactions,
        isPinned: update.isPinned ?? existing.isPinned,
        replyToMessageId: update.replyToMessageId ?? existing.replyToMessageId,
        poll: update.poll ?? existing.poll,
        replyMarkup: update.replyMarkup ?? existing.replyMarkup,
        serviceMessage: update.serviceMessage ?? existing.serviceMessage,
        messageThreadId: update.messageThreadId ?? existing.messageThreadId,
      );
      _messages[identity] = withMetadata;
      return MessageReduction(message: withMetadata, inserted: false);
    }
    final edited = existing.copyWith(
      originalText: update.text,
      delivery: update.delivery,
      media: update.media,
      entities: update.entities,
      unsupportedContentType: update.unsupportedContentType,
      sender: update.sender,
      clearUnsupportedContentType: update.unsupportedContentType == null,
      clearMedia: update.media == null,
      status: update.status,
      mediaAlbumId: update.mediaAlbumId,
      dateUnixSeconds: update.dateUnixSeconds,
      canRetry: update.canRetry,
      reactions: update.reactions.isEmpty
          ? existing.reactions
          : update.reactions,
      isPinned: update.isPinned ?? existing.isPinned,
      replyToMessageId: update.replyToMessageId ?? existing.replyToMessageId,
      poll: update.poll ?? existing.poll,
      replyMarkup: update.replyMarkup ?? existing.replyMarkup,
      serviceMessage: update.serviceMessage,
      messageThreadId: update.messageThreadId,
      translationPhase: LocalTranslationPhase.none,
      clearTranslatedText: true,
      clearRequestKey: true,
      clearError: true,
    );
    _messages[identity] = edited;
    return MessageReduction(message: edited, inserted: false);
  }

  bool applyReactions(TelegramMessageReactionsUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    final existing = _messages[identity];
    if (existing == null) return false;
    _messages[identity] = existing.copyWith(reactions: update.reactions);
    return true;
  }

  bool applyPoll(TelegramPollUpdate update) {
    var changed = false;
    for (final entry in _messages.entries.toList(growable: false)) {
      if (entry.value.poll?.id != update.poll.id) continue;
      _messages[entry.key] = entry.value.copyWith(poll: update.poll);
      changed = true;
    }
    return changed;
  }

  bool applyPinned(TelegramMessagePinnedUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    final existing = _messages[identity];
    if (existing == null || existing.isPinned == update.isPinned) return false;
    _messages[identity] = existing.copyWith(isPinned: update.isPinned);
    return true;
  }

  void replace(LocalMessageState message) {
    if (!_messages.containsKey(message.identity)) {
      throw StateError('message is not present in the local projection');
    }
    _messages[message.identity] = message;
  }

  void removeAll(TelegramMessagesDeletedUpdate update) {
    for (final messageId in update.messageIds) {
      final identity = MessageIdentity(
        chatId: update.chatId,
        messageId: messageId,
      );
      _deletedMessages.add(identity);
      _messages.remove(identity);
    }
  }

  void clearChat(ChatId chatId) {
    final identities = _messages.keys
        .where((identity) => identity.chatId == chatId)
        .toList(growable: false);
    for (final identity in identities) {
      _messages.remove(identity);
      _deletedMessages.add(identity);
    }
  }

  void replaceIdentity(TelegramMessageIdentityChangedUpdate update) {
    final oldIdentity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.oldMessageId,
    );
    final existing = _messages.remove(oldIdentity);
    final incoming = update.message;
    final newIdentity = MessageIdentity(
      chatId: incoming.chatId,
      messageId: incoming.messageId,
    );
    _messages[newIdentity] = LocalMessageState(
      identity: newIdentity,
      originalText: incoming.text,
      isOutgoing: incoming.isOutgoing,
      delivery: incoming.delivery,
      media: incoming.media,
      entities: incoming.entities,
      unsupportedContentType: incoming.unsupportedContentType,
      sender: incoming.sender,
      dateUnixSeconds: incoming.dateUnixSeconds,
      status: incoming.status,
      translationPhase:
          existing != null && existing.originalText == incoming.text
          ? existing.translationPhase
          : LocalTranslationPhase.none,
      translatedText: existing?.originalText == incoming.text
          ? existing?.translatedText
          : null,
      translationRequestKey: existing?.originalText == incoming.text
          ? existing?.translationRequestKey
          : null,
      translationError: existing?.originalText == incoming.text
          ? existing?.translationError
          : null,
      isPinned: incoming.isPinned ?? false,
      replyToMessageId: incoming.replyToMessageId,
    );
  }

  void applyStatus(TelegramMessageStatusUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    final existing = _messages[identity];
    if (existing != null) {
      _messages[identity] = existing.copyWith(
        status: update.status,
        canRetry: update.canRetry,
      );
    }
  }

  static bool _sameEntities(
    List<TelegramTextEntity> left,
    List<TelegramTextEntity> right,
  ) {
    if (identical(left, right)) return true;
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  static bool _sameReactions(
    List<TelegramMessageReaction> left,
    List<TelegramMessageReaction> right,
  ) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  Set<ChatId> resolveSenderName(TelegramSenderNameUpdate update) {
    final changed = <ChatId>{};
    for (final entry in _messages.entries.toList(growable: false)) {
      final sender = entry.value.sender;
      if (sender == null ||
          sender.kind != update.kind ||
          sender.id != update.id ||
          (sender.displayName == update.displayName &&
              (update.avatarLocalPath == null ||
                  sender.avatarLocalPath == update.avatarLocalPath))) {
        continue;
      }
      _messages[entry.key] = entry.value.copyWith(
        sender: sender.withProfile(
          displayName: update.displayName,
          avatarLocalPath: update.avatarLocalPath,
        ),
      );
      changed.add(entry.key.chatId);
    }
    return changed;
  }

  void markOutgoingRead(TelegramOutgoingReadUpdate update) {
    for (final entry in _messages.entries.toList(growable: false)) {
      final message = entry.value;
      if (entry.key.chatId == update.chatId &&
          message.isOutgoing &&
          entry.key.messageId > 0 &&
          entry.key.messageId <= update.lastReadMessageId) {
        _messages[entry.key] = message.copyWith(
          status: TelegramMessageStatus.read,
        );
      }
    }
  }

  void markIncomingRead(TelegramIncomingReadUpdate update) {
    for (final entry in _messages.entries.toList(growable: false)) {
      final message = entry.value;
      if (entry.key.chatId == update.chatId &&
          !message.isOutgoing &&
          entry.key.messageId > 0 &&
          entry.key.messageId <= update.lastReadInboxMessageId) {
        _messages[entry.key] = message.copyWith(
          status: TelegramMessageStatus.read,
        );
      }
    }
  }

  void applyLocalFileUpdate(TelegramLocalFileUpdate update) {
    for (final entry in _messages.entries.toList(growable: false)) {
      final message = entry.value;
      final media = message.media;
      if (media?.fileId == update.fileId ||
          media?.thumbnailFileId == update.fileId) {
        final isThumbnail = media?.thumbnailFileId == update.fileId;
        _messages[entry.key] = message.copyWith(
          media: media!.copyWith(
            localPath:
                isThumbnail ||
                    !update.isDownloadingCompleted ||
                    update.localPath.isEmpty
                ? null
                : update.localPath,
            thumbnailLocalPath:
                isThumbnail &&
                    update.isDownloadingCompleted &&
                    update.localPath.isNotEmpty
                ? update.localPath
                : null,
            isDownloading: isThumbnail
                ? media.isDownloading
                : update.isDownloadingActive,
            downloadProgressPercent: isThumbnail
                ? media.downloadProgressPercent
                : update.downloadProgressPercent,
            isUploading: isThumbnail
                ? media.isUploading
                : update.isUploadingActive,
            uploadProgressPercent: isThumbnail
                ? media.uploadProgressPercent
                : update.uploadProgressPercent,
          ),
        );
      }
    }
  }
}
