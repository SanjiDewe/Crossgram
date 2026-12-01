import '../../chat/domain/chat_id.dart';

final class CapturedVoiceAudio {
  CapturedVoiceAudio({
    required List<int> bytes,
    required this.format,
    required this.durationMilliseconds,
  }) : bytes = List<int>.unmodifiable(bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'must not be empty');
    }
    if (format.trim().isEmpty) {
      throw ArgumentError.value(format, 'format', 'must not be blank');
    }
    if (durationMilliseconds < 1 || durationMilliseconds > 180000) {
      throw ArgumentError.value(
        durationMilliseconds,
        'durationMilliseconds',
        'must be between 1 and 180000',
      );
    }
  }

  final List<int> bytes;
  final String format;
  final int durationMilliseconds;
}

abstract interface class VoiceRecorderPort {
  Future<void> start();

  Future<CapturedVoiceAudio> stop();

  Future<void> cancel();
}

final class VoiceTranslationResult {
  const VoiceTranslationResult({
    required this.requestKey,
    required this.transcript,
    required this.translatedText,
    required this.processedDurationMilliseconds,
  });

  final String requestKey;
  final String transcript;
  final String translatedText;
  final int processedDurationMilliseconds;
}

abstract interface class VoiceTranslationApiPort {
  Future<VoiceTranslationResult> process({
    required String requestKey,
    required ChatId chatId,
    required CapturedVoiceAudio audio,
    required String targetLanguage,
  });

  Future<void> cancel({required String requestKey});
}
