import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';

void main() {
  group('TranslationPreferences', () {
    test('defaults Send Directly to off and applies the global language', () {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Bahasa Indonesia',
      );

      expect(preferences.sendDirectly, isFalse);
      expect(
        preferences.settingsFor(const ChatId(1)).targetLanguage,
        'Bahasa Indonesia',
      );
    });

    test('isolates target language and incoming mode by chat', () {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );
      const chatA = ChatId(100);
      const chatB = ChatId(200);

      preferences
        ..setChatTargetLanguage(chatA, 'Japanese')
        ..setAutoTranslateIncoming(chatA, true);

      expect(preferences.settingsFor(chatA).targetLanguage, 'Japanese');
      expect(preferences.settingsFor(chatA).autoTranslateIncoming, isTrue);
      expect(preferences.settingsFor(chatB).targetLanguage, 'English');
      expect(preferences.settingsFor(chatB).autoTranslateIncoming, isFalse);
    });

    test('keeps Send Directly global', () {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );

      preferences.setSendDirectly(true);

      expect(preferences.sendDirectly, isTrue);
      expect(
        preferences.settingsFor(const ChatId(1)).targetLanguage,
        'English',
      );
      expect(
        preferences.settingsFor(const ChatId(2)).targetLanguage,
        'English',
      );
    });

    test('rejects a blank language', () {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      );

      expect(
        () => preferences.setChatTargetLanguage(const ChatId(1), '   '),
        throwsArgumentError,
      );
    });
  });
}
