import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/infrastructure/transient_telegram_voice_note_recorder.dart';

final class _FakeDriver implements TelegramVoiceNoteCaptureDriver {
  _FakeDriver({this.permission = true, this.supported = true});

  bool permission;
  bool supported;
  bool failStart = false;
  bool failStop = false;
  String? path;
  int cancelCalls = 0;
  int disposeCalls = 0;

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<bool> supportsM4a() async => supported;

  @override
  Future<void> start(String path) async {
    this.path = path;
    await File(path).writeAsBytes([1, 2, 3]);
    if (failStart) throw StateError('start failed');
  }

  @override
  Future<String?> stop() async {
    if (failStop) throw StateError('stop failed');
    return path;
  }
}

void main() {
  late Directory temporaryDirectory;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'sanovabase-voice-note-',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  TransientTelegramVoiceNoteRecorder recorderFor(_FakeDriver driver) =>
      TransientTelegramVoiceNoteRecorder(
        driver: driver,
        temporaryDirectoryLoader: () async => temporaryDirectory,
        random: Random(42),
      );

  test(
    'records an M4A in temporary storage and deletes it after use',
    () async {
      final driver = _FakeDriver();
      final recorder = recorderFor(driver);

      await recorder.start();
      final recordedPath = driver.path!;
      expect(recordedPath, endsWith('.m4a'));
      expect(File(recordedPath).parent.parent.path, temporaryDirectory.path);
      final result = await recorder.stop();

      expect(result.path, recordedPath);
      expect(result.durationSeconds, greaterThanOrEqualTo(1));
      expect(await File(recordedPath).exists(), isTrue);
      await recorder.discard(result.path);
      expect(await File(recordedPath).exists(), isFalse);
      await recorder.dispose();
    },
  );

  test('cancel discards the temporary recording', () async {
    final driver = _FakeDriver();
    final recorder = recorderFor(driver);
    await recorder.start();
    final path = driver.path!;

    await recorder.cancel();

    expect(driver.cancelCalls, 1);
    expect(await File(path).exists(), isFalse);
    await recorder.dispose();
  });

  test('startup removes abandoned recordings from an earlier process', () async {
    final voiceDirectory = Directory(
      '${temporaryDirectory.path}${Platform.pathSeparator}sanovabase_voice_notes',
    );
    await voiceDirectory.create();
    final abandoned = File(
      '${voiceDirectory.path}${Platform.pathSeparator}abandoned.m4a',
    );
    await abandoned.writeAsBytes([4, 5, 6]);
    final driver = _FakeDriver();
    final recorder = recorderFor(driver);

    await recorder.start();

    expect(await abandoned.exists(), isFalse);
    expect(await File(driver.path!).exists(), isTrue);
    await recorder.cancel();
    await recorder.dispose();
  });

  test('dispose removes a completed but not yet sent recording', () async {
    final driver = _FakeDriver();
    final recorder = recorderFor(driver);
    await recorder.start();
    final completed = await recorder.stop();

    await recorder.dispose();

    expect(await File(completed.path).exists(), isFalse);
  });

  test('permission and encoder failures happen before file creation', () async {
    final deniedDriver = _FakeDriver(permission: false);
    final deniedRecorder = recorderFor(deniedDriver);
    await expectLater(
      deniedRecorder.start(),
      throwsA(isA<TelegramVoiceNotePermissionDenied>()),
    );
    expect(deniedDriver.path, isNull);
    await deniedRecorder.dispose();

    final unsupportedDriver = _FakeDriver(supported: false);
    final unsupportedRecorder = recorderFor(unsupportedDriver);
    await expectLater(
      unsupportedRecorder.start(),
      throwsA(isA<TelegramVoiceNoteUnavailable>()),
    );
    expect(unsupportedDriver.path, isNull);
    await unsupportedRecorder.dispose();
  });

  test('start and stop exceptions remove partial temporary files', () async {
    final startDriver = _FakeDriver()..failStart = true;
    final startRecorder = recorderFor(startDriver);
    await expectLater(startRecorder.start(), throwsStateError);
    expect(await File(startDriver.path!).exists(), isFalse);
    await startRecorder.dispose();

    final stopDriver = _FakeDriver()..failStop = true;
    final stopRecorder = recorderFor(stopDriver);
    await stopRecorder.start();
    await expectLater(stopRecorder.stop(), throwsStateError);
    expect(await File(stopDriver.path!).exists(), isFalse);
    await stopRecorder.dispose();
  });

  test(
    'maximum recording duration cancels capture and removes its file',
    () async {
      final driver = _FakeDriver();
      final recorder = TransientTelegramVoiceNoteRecorder(
        driver: driver,
        temporaryDirectoryLoader: () async => temporaryDirectory,
        random: Random(42),
        maximumDuration: const Duration(milliseconds: 20),
      );
      await recorder.start();
      final path = driver.path!;
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(driver.cancelCalls, 1);
      expect(await File(path).exists(), isFalse);
      await expectLater(
        recorder.stop(),
        throwsA(isA<TelegramVoiceNoteDurationExceeded>()),
      );
      await recorder.dispose();
    },
  );

  test(
    'dispose cancels an active recording before releasing the driver',
    () async {
      final driver = _FakeDriver();
      final recorder = recorderFor(driver);
      await recorder.start();
      final path = driver.path!;

      await recorder.dispose();

      expect(driver.cancelCalls, 1);
      expect(driver.disposeCalls, 1);
      expect(await File(path).exists(), isFalse);
    },
  );
}
