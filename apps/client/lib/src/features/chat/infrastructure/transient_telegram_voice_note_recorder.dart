import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../telegram/application/telegram_voice_note_recorder_port.dart';

final class TelegramVoiceNotePermissionDenied implements Exception {
  const TelegramVoiceNotePermissionDenied();
}

final class TelegramVoiceNoteUnavailable implements Exception {
  const TelegramVoiceNoteUnavailable(this.reason);

  final String reason;
}

final class TelegramVoiceNoteDurationExceeded implements Exception {
  const TelegramVoiceNoteDurationExceeded();
}

final class TelegramVoiceNoteCleanupFailed implements Exception {
  const TelegramVoiceNoteCleanupFailed();
}

abstract interface class TelegramVoiceNoteCaptureDriver {
  Future<bool> hasPermission();

  Future<bool> supportsM4a();

  Future<void> start(String path);

  Future<String?> stop();

  Future<void> cancel();

  Future<void> dispose();
}

final class RecordTelegramVoiceNoteCaptureDriver
    implements TelegramVoiceNoteCaptureDriver {
  RecordTelegramVoiceNoteCaptureDriver({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  static const _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 64000,
    sampleRate: 44100,
    numChannels: 1,
  );

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<bool> supportsM4a() =>
      _recorder.isEncoderSupported(AudioEncoder.aacLc);

  @override
  Future<void> start(String path) => _recorder.start(_config, path: path);

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();
}

typedef TemporaryDirectoryLoader = Future<Directory> Function();

final class TransientTelegramVoiceNoteRecorder
    implements TelegramVoiceNoteRecorderPort {
  TransientTelegramVoiceNoteRecorder({
    TelegramVoiceNoteCaptureDriver? driver,
    TemporaryDirectoryLoader? temporaryDirectoryLoader,
    Random? random,
    this._maximumDuration = const Duration(minutes: 3),
  }) : _driver = driver ?? RecordTelegramVoiceNoteCaptureDriver(),
       _temporaryDirectoryLoader =
           temporaryDirectoryLoader ?? getTemporaryDirectory,
       _random = random ?? Random.secure();

  final TelegramVoiceNoteCaptureDriver _driver;
  final TemporaryDirectoryLoader _temporaryDirectoryLoader;
  final Random _random;
  final Duration _maximumDuration;
  String? _activePath;
  Stopwatch? _stopwatch;
  Timer? _limitTimer;
  final Set<String> _ownedPaths = {};
  bool _durationExceeded = false;
  bool _cleanedPreviousRecordings = false;
  bool _disposed = false;

  @override
  Future<void> start() async {
    _ensureUsable();
    if (_activePath != null) {
      throw StateError('Telegram voice-note recording is already active');
    }
    if (!await _driver.hasPermission()) {
      throw const TelegramVoiceNotePermissionDenied();
    }
    if (!await _driver.supportsM4a()) {
      throw const TelegramVoiceNoteUnavailable('m4a_encoder_unsupported');
    }

    final directory = Directory(
      '${(await _temporaryDirectoryLoader()).path}${Platform.pathSeparator}sanovabase_voice_notes',
    );
    await directory.create(recursive: true);
    if (!_cleanedPreviousRecordings) {
      await _cleanPreviousRecordings(directory);
      _cleanedPreviousRecordings = true;
    }
    final fileName = List<String>.generate(
      4,
      (_) => _random.nextInt(1 << 32).toRadixString(16).padLeft(8, '0'),
    ).join();
    final path = '${directory.path}${Platform.pathSeparator}$fileName.m4a';
    try {
      await _driver.start(path);
      _activePath = path;
      _ownedPaths.add(path);
      _stopwatch = Stopwatch()..start();
      _durationExceeded = false;
      _limitTimer = Timer(_maximumDuration, () {
        _durationExceeded = true;
        unawaited(_cancelActive(preserveDurationExceeded: true));
      });
    } on Object {
      await _deleteIfPresent(path);
      rethrow;
    }
  }

  @override
  Future<TelegramVoiceNoteRecording> stop() async {
    _ensureUsable();
    final path = _activePath;
    final stopwatch = _stopwatch;
    if (path == null || stopwatch == null) {
      if (_durationExceeded) {
        _durationExceeded = false;
        throw const TelegramVoiceNoteDurationExceeded();
      }
      throw StateError('Telegram voice-note recording is not active');
    }
    _clearActive();
    try {
      final recordedPath = await _driver.stop();
      if (recordedPath != null && recordedPath != path) {
        throw const TelegramVoiceNoteUnavailable('recorded_path_mismatch');
      }
      final duration = stopwatch.elapsed;
      if (duration > _maximumDuration || _durationExceeded) {
        _durationExceeded = false;
        throw const TelegramVoiceNoteDurationExceeded();
      }
      final file = File(path);
      if (!await file.exists() || await file.length() == 0) {
        throw const TelegramVoiceNoteUnavailable('recording_empty');
      }
      return TelegramVoiceNoteRecording(
        path: path,
        durationSeconds: max(
          1,
          duration.inSeconds + (duration.inMilliseconds % 1000 == 0 ? 0 : 1),
        ),
      );
    } on Object {
      await _deleteIfPresent(path);
      rethrow;
    }
  }

  @override
  Future<void> cancel() => _cancelActive(preserveDurationExceeded: false);

  Future<void> _cancelActive({required bool preserveDurationExceeded}) async {
    final path = _activePath;
    if (path == null) return;
    _clearActive();
    final durationExceeded = _durationExceeded;
    _durationExceeded = preserveDurationExceeded && durationExceeded;
    try {
      await _driver.cancel();
    } finally {
      await _deleteIfPresent(path);
    }
  }

  void _clearActive() {
    _activePath = null;
    _stopwatch?.stop();
    _stopwatch = null;
    _limitTimer?.cancel();
    _limitTimer = null;
  }

  @override
  Future<void> discard(String path) => _deleteIfPresent(path);

  Future<void> _deleteIfPresent(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      throw const TelegramVoiceNoteCleanupFailed();
    }
    _ownedPaths.remove(path);
  }

  Future<void> _cleanPreviousRecordings(Directory directory) async {
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is File && entity.path.toLowerCase().endsWith('.m4a')) {
          await _deleteIfPresent(entity.path);
        }
      }
    } on FileSystemException {
      throw const TelegramVoiceNoteCleanupFailed();
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    if (_activePath != null) await cancel();
    _disposed = true;
    Object? cleanupError;
    for (final path in _ownedPaths.toList(growable: false)) {
      try {
        await _deleteIfPresent(path);
      } on TelegramVoiceNoteCleanupFailed catch (error) {
        cleanupError ??= error;
      }
    }
    await _driver.dispose();
    if (cleanupError != null) throw cleanupError;
  }

  void _ensureUsable() {
    if (_disposed) throw StateError('voice-note recorder is disposed');
  }
}
