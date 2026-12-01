import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import '../application/voice_translation_ports.dart';

final class VoiceRecordingPermissionDenied implements Exception {
  const VoiceRecordingPermissionDenied();
}

final class VoiceRecordingUnavailable implements Exception {
  const VoiceRecordingUnavailable(this.reason);

  final String reason;
}

final class VoiceRecordingDurationExceeded implements Exception {
  const VoiceRecordingDurationExceeded();
}

final class PcmCaptureSession {
  const PcmCaptureSession({
    required this.bytes,
    required this.sampleRateHz,
    required this.channelCount,
  });

  final Stream<Uint8List> bytes;
  final int Function() sampleRateHz;
  final int Function() channelCount;
}

abstract interface class PcmCaptureDriver {
  Future<bool> hasPermission();

  Future<bool> supportsPcm16();

  Future<PcmCaptureSession> start();

  Future<void> stop();

  Future<void> cancel();

  Future<void> dispose();
}

final class RecordPcmCaptureDriver implements PcmCaptureDriver {
  RecordPcmCaptureDriver({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  static const _requestedConfig = RecordConfig(
    encoder: AudioEncoder.pcm16bits,
    sampleRate: 16000,
    numChannels: 1,
  );

  final AudioRecorder _recorder;

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() async {
    await _recorder.setOnConfigChanged(null);
    await _recorder.dispose();
  }

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<PcmCaptureSession> start() async {
    var actualConfig = _requestedConfig;
    await _recorder.setOnConfigChanged((config) => actualConfig = config);
    final stream = await _recorder.startStream(_requestedConfig);
    return PcmCaptureSession(
      bytes: stream,
      sampleRateHz: () => actualConfig.sampleRate,
      channelCount: () => actualConfig.numChannels,
    );
  }

  @override
  Future<void> stop() async {
    await _recorder.stop();
  }

  @override
  Future<bool> supportsPcm16() =>
      _recorder.isEncoderSupported(AudioEncoder.pcm16bits);
}

final class TransientWavVoiceRecorder implements VoiceRecorderPort {
  TransientWavVoiceRecorder({PcmCaptureDriver? driver})
    : _driver = driver ?? RecordPcmCaptureDriver();

  static const int _maxDurationMilliseconds = 180000;
  static const Duration _streamCloseTimeout = Duration(seconds: 5);

  final PcmCaptureDriver _driver;

  PcmCaptureSession? _session;
  BytesBuilder? _audio;
  StreamSubscription<Uint8List>? _subscription;
  Completer<void>? _streamDone;
  Object? _streamError;
  bool _disposed = false;

  @override
  Future<void> start() async {
    _ensureUsable();
    if (_session != null) {
      throw StateError('voice recording is already active');
    }
    if (!await _driver.hasPermission()) {
      throw const VoiceRecordingPermissionDenied();
    }
    if (!await _driver.supportsPcm16()) {
      throw const VoiceRecordingUnavailable('pcm16_stream_unsupported');
    }
    final session = await _driver.start();
    final audio = BytesBuilder(copy: false);
    final done = Completer<void>();
    _streamError = null;
    _session = session;
    _audio = audio;
    _streamDone = done;
    _subscription = session.bytes.listen(
      audio.add,
      onError: (Object error, StackTrace stackTrace) {
        _streamError = error;
        if (!done.isCompleted) {
          done.complete();
        }
      },
      onDone: () {
        if (!done.isCompleted) {
          done.complete();
        }
      },
      cancelOnError: true,
    );
  }

  @override
  Future<CapturedVoiceAudio> stop() async {
    _ensureUsable();
    final session = _session;
    final audio = _audio;
    final subscription = _subscription;
    final done = _streamDone;
    if (session == null ||
        audio == null ||
        subscription == null ||
        done == null) {
      throw StateError('voice recording is not active');
    }
    _clearActiveSession();
    try {
      await _driver.stop();
      await done.future.timeout(_streamCloseTimeout);
      if (_streamError != null) {
        throw const VoiceRecordingUnavailable('pcm_stream_failed');
      }
      final pcmBytes = audio.takeBytes();
      final sampleRateHz = session.sampleRateHz();
      final channelCount = session.channelCount();
      if (sampleRateHz <= 0 || channelCount < 1 || channelCount > 2) {
        throw const VoiceRecordingUnavailable('invalid_capture_configuration');
      }
      final bytesPerFrame = channelCount * 2;
      if (pcmBytes.isEmpty || pcmBytes.length % bytesPerFrame != 0) {
        throw const VoiceRecordingUnavailable('invalid_pcm_stream');
      }
      final frameCount = pcmBytes.length ~/ bytesPerFrame;
      final durationMilliseconds = (frameCount * 1000 / sampleRateHz).ceil();
      if (durationMilliseconds > _maxDurationMilliseconds) {
        throw const VoiceRecordingDurationExceeded();
      }
      return CapturedVoiceAudio(
        bytes: _wrapPcmAsWav(
          pcmBytes,
          sampleRateHz: sampleRateHz,
          channelCount: channelCount,
        ),
        format: 'wav',
        durationMilliseconds: durationMilliseconds,
      );
    } on TimeoutException {
      throw const VoiceRecordingUnavailable('pcm_stream_close_timeout');
    } finally {
      _streamError = null;
      await subscription.cancel();
      audio.clear();
    }
  }

  @override
  Future<void> cancel() async {
    _ensureUsable();
    final subscription = _subscription;
    final audio = _audio;
    if (_session == null) {
      return;
    }
    _clearActiveSession();
    try {
      await _driver.cancel();
    } finally {
      _streamError = null;
      await subscription?.cancel();
      audio?.clear();
    }
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    if (_session != null) {
      await cancel();
    }
    _disposed = true;
    await _driver.dispose();
  }

  void _clearActiveSession() {
    _session = null;
    _audio = null;
    _subscription = null;
    _streamDone = null;
  }

  void _ensureUsable() {
    if (_disposed) {
      throw StateError('voice recorder is disposed');
    }
  }

  static Uint8List _wrapPcmAsWav(
    Uint8List pcmBytes, {
    required int sampleRateHz,
    required int channelCount,
  }) {
    const headerSize = 44;
    const bitsPerSample = 16;
    final output = Uint8List(headerSize + pcmBytes.length);
    final header = ByteData.sublistView(output, 0, headerSize);
    output.setRange(0, 4, 'RIFF'.codeUnits);
    header.setUint32(4, output.length - 8, Endian.little);
    output.setRange(8, 12, 'WAVE'.codeUnits);
    output.setRange(12, 16, 'fmt '.codeUnits);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channelCount, Endian.little);
    header.setUint32(24, sampleRateHz, Endian.little);
    header.setUint32(
      28,
      sampleRateHz * channelCount * bitsPerSample ~/ 8,
      Endian.little,
    );
    header.setUint16(32, channelCount * bitsPerSample ~/ 8, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    output.setRange(36, 40, 'data'.codeUnits);
    header.setUint32(40, pcmBytes.length, Endian.little);
    output.setRange(headerSize, output.length, pcmBytes);
    return output;
  }
}
