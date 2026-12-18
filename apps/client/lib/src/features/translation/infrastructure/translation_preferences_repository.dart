import 'dart:convert';

import '../../../core/security/secure_secret_store.dart';
import '../../chat/domain/chat_id.dart';
import '../application/translation_preferences.dart';
import '../domain/chat_translation_settings.dart';

final class TranslationPreferencesRepository {
  TranslationPreferencesRepository(this._storage, {String? accountKey})
    : _storageKey = accountKey == null
          ? _legacyStorageKey
          : _accountStorageKey(accountKey),
      accountKey = accountKey;

  static const _legacyStorageKey = 'sanovabase.translation_preferences.v1';
  static const _accountKeyPattern =
      r'^(?:telegram-[1-9][0-9]*|pending-[1-9][0-9]*)$';
  static const _maximumOverrides = 1000;
  final SecureStoragePort _storage;
  final String? accountKey;
  final String _storageKey;

  static String _accountStorageKey(String accountKey) {
    if (!RegExp(_accountKeyPattern).hasMatch(accountKey)) {
      throw ArgumentError.value(accountKey, 'accountKey');
    }
    return 'crossgram.account.$accountKey.translation_preferences.v1';
  }

  /// Rebinds a legacy runtime to the account that TDLib identified after login.
  /// The current in-memory value wins only when that account has no namespace
  /// yet; an existing account namespace is never overwritten.
  Future<TranslationPreferencesRepository> migrateLegacyToAccount(
    String accountKey,
    TranslationPreferences current,
  ) async {
    final scoped = TranslationPreferencesRepository(
      _storage,
      accountKey: accountKey,
    );
    if (await _storage.read(scoped._storageKey) == null) {
      await scoped.save(current);
    }
    if (accountKey.startsWith('telegram-')) {
      await _storage.delete(_legacyStorageKey);
    }
    return scoped;
  }

  Future<TranslationPreferences> load({
    required String defaultTargetLanguage,
  }) async {
    final encoded = await _storage.read(_storageKey);
    if (encoded == null) {
      return TranslationPreferences(
        defaultTargetLanguage: defaultTargetLanguage,
      );
    }
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        throw const FormatException('invalid preferences envelope');
      }
      final language = decoded['default_target_language'];
      final sendDirectly = decoded['send_directly'];
      final autoplayVideo = decoded['autoplay_video'];
      final autoDownloadWifi = decoded['auto_download_wifi'];
      final autoDownloadCellular = decoded['auto_download_cellular'];
      final autoDownloadWifiLimitMb = decoded['auto_download_wifi_limit_mb'];
      final themeMode = decoded['theme_mode'];
      final overrides = decoded['chat_overrides'];
      if (language is! String ||
          language.trim().isEmpty ||
          sendDirectly is! bool ||
          overrides is! Map<String, dynamic> ||
          overrides.length > _maximumOverrides) {
        throw const FormatException('invalid preferences fields');
      }
      final parsedOverrides = <ChatId, ChatTranslationSettings>{};
      for (final entry in overrides.entries) {
        final chatId = int.tryParse(entry.key);
        final value = entry.value;
        if (chatId == null ||
            value is! Map<String, dynamic> ||
            value['target_language'] is! String ||
            (value['target_language'] as String).trim().isEmpty ||
            value['auto_translate_incoming'] is! bool) {
          throw const FormatException('invalid chat preference');
        }
        parsedOverrides[ChatId(chatId)] = ChatTranslationSettings(
          targetLanguage: value['target_language'] as String,
          autoTranslateIncoming: value['auto_translate_incoming'] as bool,
        );
      }
      return TranslationPreferences.fromSnapshot(
        TranslationPreferencesSnapshot(
          defaultTargetLanguage: language,
          sendDirectly: sendDirectly,
          autoplayVideo: autoplayVideo is! bool ? true : autoplayVideo,
          autoDownloadWifi: autoDownloadWifi is! bool
              ? false
              : autoDownloadWifi,
          autoDownloadCellular: autoDownloadCellular is! bool
              ? false
              : autoDownloadCellular,
          autoDownloadWifiLimitMb:
              const [5, 10, 25, 50, 100].contains(autoDownloadWifiLimitMb)
              ? autoDownloadWifiLimitMb as int
              : 10,
          themeMode: switch (themeMode) {
            'light' => CrossgramThemeMode.light,
            'dark' => CrossgramThemeMode.dark,
            _ => CrossgramThemeMode.system,
          },
          chatOverrides: parsedOverrides,
        ),
      );
    } on FormatException {
      throw const TranslationPreferencesStorageException('preferences_corrupt');
    }
  }

  Future<void> save(TranslationPreferences preferences) async {
    final snapshot = preferences.snapshot();
    if (snapshot.chatOverrides.length > _maximumOverrides) {
      throw const TranslationPreferencesStorageException(
        'too_many_chat_overrides',
      );
    }
    final overrides = <String, Object?>{};
    for (final entry in snapshot.chatOverrides.entries) {
      overrides[entry.key.value.toString()] = {
        'target_language': entry.value.targetLanguage,
        'auto_translate_incoming': entry.value.autoTranslateIncoming,
      };
    }
    final encoded = jsonEncode({
      'version': 1,
      'default_target_language': snapshot.defaultTargetLanguage,
      'send_directly': snapshot.sendDirectly,
      'autoplay_video': snapshot.autoplayVideo,
      'auto_download_wifi': snapshot.autoDownloadWifi,
      'auto_download_cellular': snapshot.autoDownloadCellular,
      'auto_download_wifi_limit_mb': snapshot.autoDownloadWifiLimitMb,
      'theme_mode': snapshot.themeMode.name,
      'chat_overrides': overrides,
    });
    await _storage.write(_storageKey, encoded);
    if (await _storage.read(_storageKey) != encoded) {
      throw const TranslationPreferencesStorageException(
        'preferences_write_failed',
      );
    }
  }
}

final class TranslationPreferencesStorageException implements Exception {
  const TranslationPreferencesStorageException(this.code);

  final String code;
}
