import '../../chat/application/chat_message_reducer.dart';
import '../../chat/domain/chat_id.dart';
import '../../../telegram/domain/telegram_models.dart';
import 'translation_api_port.dart';
import 'translation_preferences.dart';

final class IncomingTranslationController {
  IncomingTranslationController({
    required this.preferences,
    required this.translationApi,
    required this.messages,
    required this.requestKeyFactory,
  });

  final TranslationPreferences preferences;
  final TranslationApiPort translationApi;
  final ChatMessageReducer messages;
  final String Function() requestKeyFactory;

  final Map<MessageIdentity, int> _operationVersions = {};

  Future<void> onTelegramMessage(TelegramMessageUpdate update) async {
    final reduction = messages.apply(update);
    if (!reduction.inserted ||
        update.delivery != TelegramUpdateDelivery.live ||
        update.isOutgoing ||
        update.text.trim().isEmpty ||
        !preferences.settingsFor(update.chatId).autoTranslateIncoming) {
      return;
    }
    await _translate(reduction.message.identity);
  }

  Future<void> translateManually({
    required ChatId chatId,
    required int messageId,
    String? targetLanguage,
  }) {
    return _translate(
      MessageIdentity(chatId: chatId, messageId: messageId),
      targetLanguage: targetLanguage,
    );
  }

  /// Translates a message for the manual preview dialog without changing the
  /// chat bubble's state or the saved per-chat translation preferences.
  Future<String> translatePreview({
    required ChatId chatId,
    required int messageId,
    required String targetLanguage,
  }) async {
    final identity = MessageIdentity(chatId: chatId, messageId: messageId);
    final current = messages.message(identity);
    if (current == null || current.originalText.trim().isEmpty) {
      throw StateError('message has no translatable text');
    }
    final requestKey = requestKeyFactory();
    final result = await translationApi.translate(
      requestKey: requestKey,
      chatId: chatId,
      sourceText: current.originalText,
      targetLanguage: targetLanguage,
    );
    if (result.requestKey != requestKey) {
      throw StateError('translation response request key mismatch');
    }
    final translated = result.translatedText.trim();
    if (translated.isEmpty) {
      throw StateError('translation result is empty');
    }
    return result.translatedText;
  }

  Future<void> retry({required ChatId chatId, required int messageId}) {
    return translateManually(chatId: chatId, messageId: messageId);
  }

  Future<void> cancel({required ChatId chatId, required int messageId}) async {
    final identity = MessageIdentity(chatId: chatId, messageId: messageId);
    final current = messages.message(identity);
    if (current == null ||
        current.translationPhase != LocalTranslationPhase.translating ||
        current.translationRequestKey == null) {
      return;
    }
    _operationVersions[identity] = (_operationVersions[identity] ?? 0) + 1;
    messages.replace(
      current.copyWith(
        translationPhase: LocalTranslationPhase.cancelled,
        clearTranslatedText: true,
        clearError: true,
      ),
    );
    await translationApi.cancel(requestKey: current.translationRequestKey!);
  }

  Future<void> _translate(
    MessageIdentity identity, {
    String? targetLanguage,
  }) async {
    final current = messages.message(identity);
    if (current == null) {
      throw StateError('message is not present in the local projection');
    }
    if (current.originalText.trim().isEmpty) {
      throw StateError('message has no translatable text');
    }

    final requestKey = requestKeyFactory();
    final operationVersion = (_operationVersions[identity] ?? 0) + 1;
    _operationVersions[identity] = operationVersion;
    messages.replace(
      current.copyWith(
        translationPhase: LocalTranslationPhase.translating,
        translationRequestKey: requestKey,
        clearTranslatedText: true,
        clearError: true,
      ),
    );

    try {
      final result = await translationApi.translate(
        requestKey: requestKey,
        chatId: identity.chatId,
        sourceText: current.originalText,
        targetLanguage:
            targetLanguage ??
            preferences.settingsFor(identity.chatId).targetLanguage,
      );
      if (_operationVersions[identity] != operationVersion) {
        return;
      }
      if (result.requestKey != requestKey) {
        throw StateError('translation response request key mismatch');
      }
      final translated = result.translatedText.trim();
      if (translated.isEmpty) {
        throw StateError('translation result is empty');
      }
      final latest = messages.message(identity);
      if (latest == null || latest.originalText != current.originalText) {
        return;
      }
      messages.replace(
        latest.copyWith(
          translationPhase: LocalTranslationPhase.translated,
          translatedText: result.translatedText,
          translationRequestKey: requestKey,
          clearError: true,
        ),
      );
    } on Object catch (error) {
      if (_operationVersions[identity] != operationVersion) {
        return;
      }
      final latest = messages.message(identity);
      if (latest == null) {
        return;
      }
      messages.replace(
        latest.copyWith(
          translationPhase: LocalTranslationPhase.failed,
          clearTranslatedText: true,
          translationRequestKey: requestKey,
          translationError: error.runtimeType.toString(),
        ),
      );
    }
  }
}
