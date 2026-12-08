final class TelegramVoiceNoteRecording {
  const TelegramVoiceNoteRecording({
    required this.path,
    required this.durationSeconds,
  });

  final String path;
  final int durationSeconds;
}

abstract interface class TelegramVoiceNoteRecorderPort {
  Future<void> start();

  Future<TelegramVoiceNoteRecording> stop();

  Future<void> cancel();

  Future<void> discard(String path);

  Future<void> dispose();
}
