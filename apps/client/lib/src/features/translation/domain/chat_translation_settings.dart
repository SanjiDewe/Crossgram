final class ChatTranslationSettings {
  const ChatTranslationSettings({
    required this.targetLanguage,
    this.autoTranslateIncoming = false,
  });

  final String targetLanguage;
  final bool autoTranslateIncoming;

  ChatTranslationSettings copyWith({
    String? targetLanguage,
    bool? autoTranslateIncoming,
  }) {
    return ChatTranslationSettings(
      targetLanguage: targetLanguage ?? this.targetLanguage,
      autoTranslateIncoming:
          autoTranslateIncoming ?? this.autoTranslateIncoming,
    );
  }
}
