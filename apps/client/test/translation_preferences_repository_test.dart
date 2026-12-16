import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/features/translation/infrastructure/translation_preferences_repository.dart';

final class _MemoryStorage implements SecureStoragePort {
  final values = <String, String>{};
  bool discardWrites = false;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (!discardWrites) values[key] = value;
  }
}

void main() {
  group('TranslationPreferencesRepository', () {
    test('uses configured defaults when no persisted value exists', () async {
      final repository = TranslationPreferencesRepository(_MemoryStorage());

      final preferences = await repository.load(
        defaultTargetLanguage: 'Indonesian',
      );

      expect(preferences.defaultTargetLanguage, 'Indonesian');
      expect(preferences.sendDirectly, isFalse);
      expect(
        preferences.settingsFor(const ChatId(10)).autoTranslateIncoming,
        isFalse,
      );
    });

    test('round-trips global and per-chat preferences', () async {
      final storage = _MemoryStorage();
      final repository = TranslationPreferencesRepository(storage);
      final preferences = await repository.load(
        defaultTargetLanguage: 'English',
      );
      preferences
        ..setDefaultTargetLanguage('Japanese')
        ..setSendDirectly(true)
        ..setThemeMode(CrossgramThemeMode.dark)
        ..setChatTargetLanguage(const ChatId(42), 'Indonesian')
        ..setAutoTranslateIncoming(const ChatId(42), true);

      await repository.save(preferences);
      final restored = await repository.load(defaultTargetLanguage: 'ignored');

      expect(restored.defaultTargetLanguage, 'Japanese');
      expect(restored.sendDirectly, isTrue);
      expect(restored.themeMode, CrossgramThemeMode.dark);
      expect(
        restored.settingsFor(const ChatId(42)).targetLanguage,
        'Indonesian',
      );
      expect(
        restored.settingsFor(const ChatId(42)).autoTranslateIncoming,
        isTrue,
      );
    });

    test('fails closed when persisted JSON is corrupt', () async {
      final storage = _MemoryStorage()
        ..values['sanovabase.translation_preferences.v1'] = '{broken';
      final repository = TranslationPreferencesRepository(storage);

      await expectLater(
        repository.load(defaultTargetLanguage: 'English'),
        throwsA(
          isA<TranslationPreferencesStorageException>().having(
            (error) => error.code,
            'code',
            'preferences_corrupt',
          ),
        ),
      );
    });

    test('detects a failed secure-storage write read-back', () async {
      final storage = _MemoryStorage()..discardWrites = true;
      final repository = TranslationPreferencesRepository(storage);
      final preferences = await repository.load(
        defaultTargetLanguage: 'English',
      );

      await expectLater(
        repository.save(preferences),
        throwsA(
          isA<TranslationPreferencesStorageException>().having(
            (error) => error.code,
            'code',
            'preferences_write_failed',
          ),
        ),
      );
    });
  });
}
