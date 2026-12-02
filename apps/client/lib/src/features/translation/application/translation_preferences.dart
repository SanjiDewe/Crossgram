import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/domain/chat_translation_settings.dart';

/// Mutable application state for global and per-chat translation preferences.
///
/// Persistence is handled by the infrastructure repository so this domain
/// state remains independent from the storage implementation.
final class TranslationPreferences {
  TranslationPreferences({required String defaultTargetLanguage})
    : _defaultTargetLanguage = _requireLanguage(defaultTargetLanguage);

  String _defaultTargetLanguage;
  bool _sendDirectly = false;
  final Map<ChatId, ChatTranslationSettings> _chatOverrides = {};

  factory TranslationPreferences.fromSnapshot(
    TranslationPreferencesSnapshot snapshot,
  ) {
    final preferences = TranslationPreferences(
      defaultTargetLanguage: snapshot.defaultTargetLanguage,
    )..setSendDirectly(snapshot.sendDirectly);
    preferences._chatOverrides.addAll(snapshot.chatOverrides);
    return preferences;
  }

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

  TranslationPreferencesSnapshot snapshot() => TranslationPreferencesSnapshot(
    defaultTargetLanguage: _defaultTargetLanguage,
    sendDirectly: _sendDirectly,
    chatOverrides: Map<ChatId, ChatTranslationSettings>.unmodifiable(
      _chatOverrides,
    ),
  );

  static String _requireLanguage(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'language', 'must not be blank');
    }
    return normalized;
  }
}

final class TranslationPreferencesSnapshot {
  const TranslationPreferencesSnapshot({
    required this.defaultTargetLanguage,
    required this.sendDirectly,
    required this.chatOverrides,
  });

  final String defaultTargetLanguage;
  final bool sendDirectly;
  final Map<ChatId, ChatTranslationSettings> chatOverrides;
}
