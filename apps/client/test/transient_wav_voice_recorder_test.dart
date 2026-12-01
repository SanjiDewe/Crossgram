import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/voice_translation/infrastructure/transient_wav_voice_recorder.dart';

final class FakePcmCaptureDriver implements PcmCaptureDriver {
  bool permission = true;
  bool pcmSupported = true;
  bool cancelled = false;
  bool disposed = false;
  int sampleRateHz = 16000;
  int channelCount = 1;
  final stream = StreamController<Uint8List>();

  @override
  Future<void> cancel() async {
    cancelled = true;
    await stream.close();
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    if (!stream.isClosed) {
      if (stream.hasListener) {
        await stream.close();
      } else {
        unawaited(stream.close());
      }
    }
  }

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<PcmCaptureSession> start() async => PcmCaptureSession(
    bytes: stream.stream,
    sampleRateHz: () => sampleRateHz,
    channelCount: () => channelCount,
  );

  @override
  Future<void> stop() async {
    stream.add(Uint8List.fromList([1, 2, 3, 4]));
    await stream.close();
  }

  @override
  Future<bool> supportsPcm16() async => pcmSupported;
}

void main() {
  late FakePcmCaptureDriver driver;
  late TransientWavVoiceRecorder recorder;

  setUp(() {
    driver = FakePcmCaptureDriver();
    recorder = TransientWavVoiceRecorder(driver: driver);
  });

  tearDown(() async => recorder.dispose());

  test('wraps in-memory PCM as WAV without creating a content file', () async {
    await recorder.start();
    final capture = await recorder.stop();

    expect(String.fromCharCodes(capture.bytes.take(4)), 'RIFF');
    expect(String.fromCharCodes(capture.bytes.skip(8).take(4)), 'WAVE');
    expect(String.fromCharCodes(capture.bytes.skip(36).take(4)), 'data');
    expect(capture.bytes.skip(44), [1, 2, 3, 4]);
    final wav = ByteData.sublistView(Uint8List.fromList(capture.bytes));
    expect(wav.getUint32(24, Endian.little), 16000);
    expect(capture.format, 'wav');
    expect(capture.durationMilliseconds, 1);
  });

  test('uses actual capture configuration adjusted by the platform', () async {
    driver
      ..sampleRateHz = 48000
      ..channelCount = 2;

    await recorder.start();
    final capture = await recorder.stop();
    final wav = ByteData.sublistView(Uint8List.fromList(capture.bytes));

    expect(wav.getUint16(22, Endian.little), 2);
    expect(wav.getUint32(24, Endian.little), 48000);
  });

  test('permission denial fails before starting audio capture', () async {
    driver.permission = false;

    await expectLater(
      recorder.start(),
      throwsA(isA<VoiceRecordingPermissionDenied>()),
    );

    expect(driver.stream.hasListener, isFalse);
  });

  test('unsupported PCM stream fails before starting audio capture', () async {
    driver.pcmSupported = false;

    await expectLater(
      recorder.start(),
      throwsA(isA<VoiceRecordingUnavailable>()),
    );

    expect(driver.stream.hasListener, isFalse);
  });

  test('cancel discards buffered audio and returns no capture', () async {
    await recorder.start();
    driver.stream.add(Uint8List.fromList([1, 2, 3, 4]));

    await recorder.cancel();

    expect(driver.cancelled, isTrue);
    await expectLater(recorder.stop(), throwsStateError);
  });

  test('dispose cancels active capture and releases native driver', () async {
    await recorder.start();

    await recorder.dispose();

    expect(driver.cancelled, isTrue);
    expect(driver.disposed, isTrue);
    await expectLater(recorder.start(), throwsStateError);
  });
}
