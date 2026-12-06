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
    this.status = TelegramMessageStatus.sent,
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
  final TelegramMessageStatus status;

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
    bool clearMedia = false,
    TelegramMessageStatus? status,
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
      status: status ?? this.status,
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

  Iterable<LocalMessageState> get messages => _messages.values;

  LocalMessageState? message(MessageIdentity identity) => _messages[identity];

  MessageReduction apply(TelegramMessageUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    final existing = _messages[identity];
    if (existing == null) {
      final inserted = LocalMessageState(
        identity: identity,
        originalText: update.text,
        isOutgoing: update.isOutgoing,
        delivery: update.delivery,
        media: update.media,
        status: update.status,
      );
      _messages[identity] = inserted;
      return MessageReduction(message: inserted, inserted: true);
    }

    // Exact replay is a no-op. If Telegram reports an edited text, invalidate
    // the old local translation but keep the same single message identity.
    if (existing.originalText == update.text &&
        existing.media == update.media) {
      return MessageReduction(message: existing, inserted: false);
    }
    final edited = existing.copyWith(
      originalText: update.text,
      delivery: update.delivery,
      media: update.media,
      status: update.status,
      translationPhase: LocalTranslationPhase.none,
      clearTranslatedText: true,
      clearRequestKey: true,
      clearError: true,
    );
    _messages[identity] = edited;
    return MessageReduction(message: edited, inserted: false);
  }

  void replace(LocalMessageState message) {
    if (!_messages.containsKey(message.identity)) {
      throw StateError('message is not present in the local projection');
    }
    _messages[message.identity] = message;
  }

  void removeAll(TelegramMessagesDeletedUpdate update) {
    for (final messageId in update.messageIds) {
      _messages.remove(
        MessageIdentity(chatId: update.chatId, messageId: messageId),
      );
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
    );
  }

  void applyStatus(TelegramMessageStatusUpdate update) {
    final identity = MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    );
    final existing = _messages[identity];
    if (existing != null) {
      _messages[identity] = existing.copyWith(status: update.status);
    }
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

  void applyLocalFileUpdate(TelegramLocalFileUpdate update) {
    for (final entry in _messages.entries.toList(growable: false)) {
      final message = entry.value;
      final media = message.media;
      if (media?.fileId == update.fileId) {
        _messages[entry.key] = message.copyWith(
          media: media!.copyWith(
            localPath:
                update.isDownloadingCompleted && update.localPath.isNotEmpty
                ? update.localPath
                : null,
            isDownloading: update.isDownloadingActive,
          ),
        );
      }
    }
  }
}
