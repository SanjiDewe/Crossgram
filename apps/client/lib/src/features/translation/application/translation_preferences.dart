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
  bool _autoplayVideo = true;
  bool _autoDownloadWifi = false;
  bool _autoDownloadCellular = false;
  int _autoDownloadWifiLimitMb = 10;
  CrossgramThemeMode _themeMode = CrossgramThemeMode.system;
  final Map<ChatId, ChatTranslationSettings> _chatOverrides = {};

  factory TranslationPreferences.fromSnapshot(
    TranslationPreferencesSnapshot snapshot,
  ) {
    final preferences =
        TranslationPreferences(
            defaultTargetLanguage: snapshot.defaultTargetLanguage,
          )
          ..setSendDirectly(snapshot.sendDirectly)
          ..setAutoplayVideo(snapshot.autoplayVideo)
          ..setAutoDownloadWifi(snapshot.autoDownloadWifi)
          ..setAutoDownloadCellular(snapshot.autoDownloadCellular)
          ..setAutoDownloadWifiLimitMb(snapshot.autoDownloadWifiLimitMb)
          ..setThemeMode(snapshot.themeMode);
    preferences._chatOverrides.addAll(snapshot.chatOverrides);
    return preferences;
  }

  String get defaultTargetLanguage => _defaultTargetLanguage;

  bool get sendDirectly => _sendDirectly;

  /// Videos may autoplay only when the media widget is visible. Audio and
  /// voice notes intentionally have no autoplay preference.
  bool get autoplayVideo => _autoplayVideo;

  bool get autoDownloadWifi => _autoDownloadWifi;

  bool get autoDownloadCellular => _autoDownloadCellular;

  int get autoDownloadWifiLimitMb => _autoDownloadWifiLimitMb;

  CrossgramThemeMode get themeMode => _themeMode;

  void setDefaultTargetLanguage(String language) {
    _defaultTargetLanguage = _requireLanguage(language);
  }

  void setSendDirectly(bool enabled) {
    _sendDirectly = enabled;
  }

  void setAutoplayVideo(bool enabled) => _autoplayVideo = enabled;

  void setAutoDownloadWifi(bool enabled) => _autoDownloadWifi = enabled;

  void setAutoDownloadCellular(bool enabled) => _autoDownloadCellular = enabled;

  void setAutoDownloadWifiLimitMb(int megabytes) {
    if (![5, 10, 25, 50, 100].contains(megabytes)) {
      throw ArgumentError.value(megabytes, 'megabytes');
    }
    _autoDownloadWifiLimitMb = megabytes;
  }

  void setThemeMode(CrossgramThemeMode mode) => _themeMode = mode;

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
    autoplayVideo: _autoplayVideo,
    autoDownloadWifi: _autoDownloadWifi,
    autoDownloadCellular: _autoDownloadCellular,
    autoDownloadWifiLimitMb: _autoDownloadWifiLimitMb,
    themeMode: _themeMode,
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

enum CrossgramThemeMode { system, light, dark }

final class TranslationPreferencesSnapshot {
  const TranslationPreferencesSnapshot({
    required this.defaultTargetLanguage,
    required this.sendDirectly,
    required this.autoplayVideo,
    required this.autoDownloadWifi,
    required this.autoDownloadCellular,
    required this.autoDownloadWifiLimitMb,
    this.themeMode = CrossgramThemeMode.system,
    required this.chatOverrides,
  });

  final String defaultTargetLanguage;
  final bool sendDirectly;
  final bool autoplayVideo;
  final bool autoDownloadWifi;
  final bool autoDownloadCellular;
  final int autoDownloadWifiLimitMb;
  final CrossgramThemeMode themeMode;
  final Map<ChatId, ChatTranslationSettings> chatOverrides;
}
