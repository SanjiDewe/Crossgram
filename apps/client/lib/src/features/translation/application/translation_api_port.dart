import '../../chat/domain/chat_id.dart';

final class TranslationApiResult {
  const TranslationApiResult({
    required this.requestKey,
    required this.translatedText,
    required this.sourceCharacters,
  });

  final String requestKey;
  final String translatedText;
  final int sourceCharacters;
}

abstract interface class TranslationApiPort {
  Future<TranslationApiResult> translate({
    required String requestKey,
    required ChatId chatId,
    required String sourceText,
    required String targetLanguage,
  });

  Future<void> cancel({required String requestKey});
}
