import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/domain/chat_translation_settings.dart';

/// In-memory application state for translation preferences.
///
/// Persistence is delegated to a later secure local-storage adapter. The keys
/// and behavior here enforce the approved global/per-chat boundary without
/// pretending persistence already exists.
final class TranslationPreferences {
  TranslationPreferences({required String defaultTargetLanguage})
    : _defaultTargetLanguage = _requireLanguage(defaultTargetLanguage);

  String _defaultTargetLanguage;
  bool _sendDirectly = false;
  final Map<ChatId, ChatTranslationSettings> _chatOverrides = {};

  String get defaultTargetLanguage => _defaultTargetLanguage;

  bool get sendDirectly => _sendDirectly;

  void setDefaultTargetLanguage(String language) {
    _defaultTargetLanguage = _requireLanguage(language);
  }

  void setSendDirectly(bool enabled) {
    _sendDirectly = enabled;
  }

  ChatTranslationSettings settingsFor(ChatId chatId) {
    return _chatOverrides[chatId] ??
        ChatTranslationSettings(targetLanguage: _defaultTargetLanguage);
  }

  void setChatTargetLanguage(ChatId chatId, String language) {
    final current = settingsFor(chatId);
    _chatOverrides[chatId] = current.copyWith(
      targetLanguage: _requireLanguage(language),
    );
  }

  void setAutoTranslateIncoming(ChatId chatId, bool enabled) {
    final current = settingsFor(chatId);
    _chatOverrides[chatId] = current.copyWith(autoTranslateIncoming: enabled);
  }

  void removeChatOverride(ChatId chatId) {
    _chatOverrides.remove(chatId);
  }

  static String _requireLanguage(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'language', 'must not be blank');
    }
    return normalized;
  }
}
