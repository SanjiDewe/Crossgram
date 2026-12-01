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
  });

  final MessageIdentity identity;
  final String originalText;
  final bool isOutgoing;
  final TelegramUpdateDelivery delivery;
  final LocalTranslationPhase translationPhase;
  final String? translatedText;
  final String? translationRequestKey;
  final String? translationError;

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
      );
      _messages[identity] = inserted;
      return MessageReduction(message: inserted, inserted: true);
    }

    // Exact replay is a no-op. If Telegram reports an edited text, invalidate
    // the old local translation but keep the same single message identity.
    if (existing.originalText == update.text) {
      return MessageReduction(message: existing, inserted: false);
    }
    final edited = existing.copyWith(
      originalText: update.text,
      delivery: update.delivery,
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
}
