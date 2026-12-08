import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';

final class CameraMediaCapture {
  const CameraMediaCapture.photo(this.file)
    : isVideoNote = false,
      durationSeconds = null,
      videoLength = null;

  const CameraMediaCapture.videoNote(
    this.file, {
    required this.durationSeconds,
    required this.videoLength,
  }) : isVideoNote = true;

  final XFile file;
  final bool isVideoNote;
  final int? durationSeconds;
  final int? videoLength;
}

Future<CameraMediaCapture?> showCameraMediaCaptureDialog(
  BuildContext context,
) => showDialog<CameraMediaCapture>(
  context: context,
  builder: (_) => const _CameraMediaCaptureDialog(),
);

final class _CameraMediaCaptureDialog extends StatefulWidget {
  const _CameraMediaCaptureDialog();

  @override
  State<_CameraMediaCaptureDialog> createState() =>
      _CameraMediaCaptureDialogState();
}

final class _CameraMediaCaptureDialogState
    extends State<_CameraMediaCaptureDialog> {
  CameraController? _controller;
  Object? _error;
  bool _initializing = true;
  bool _recording = false;
  bool _busy = false;
  Stopwatch? _stopwatch;
  Timer? _recordingTicker;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera is available');
      final description = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        description,
        ResolutionPreset.medium,
        enableAudio: true,
      );
      _controller = controller;
      await controller.initialize();
    } on Object catch (error) {
      _error = error;
    } finally {
      if (mounted) setState(() => _initializing = false);
    }
  }

  @override
  void dispose() {
    _recordingTicker?.cancel();
    final controller = _controller;
    if (controller != null && controller.value.isRecordingVideo) {
      unawaited(controller.stopVideoRecording());
    }
    unawaited(controller?.dispose());
    super.dispose();
  }

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || _busy || _recording) return;
    setState(() => _busy = true);
    try {
      final file = await controller.takePicture();
      if (mounted) {
        Navigator.of(context).pop(CameraMediaCapture.photo(file));
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleVideoNote() async {
    final controller = _controller;
    if (controller == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (!_recording) {
        await controller.startVideoRecording();
        _stopwatch = Stopwatch()..start();
        _recordingTicker?.cancel();
        _recordingTicker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() {});
        });
        if (mounted) setState(() => _recording = true);
      } else {
        _recordingTicker?.cancel();
        _stopwatch?.stop();
        final file = await controller.stopVideoRecording();
        final size = controller.value.previewSize;
        final length = size == null
            ? 0
            : (size.width < size.height ? size.width : size.height).round();
        if (mounted) {
          Navigator.of(context).pop(
            CameraMediaCapture.videoNote(
              file,
              durationSeconds: ((_stopwatch?.elapsedMilliseconds ?? 0) ~/ 1000)
                  .clamp(1, 86400),
              videoLength: length,
            ),
          );
        }
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final controller = _controller;
    return AlertDialog(
      title: Text(l10n.camera),
      content: SizedBox(
        width: 480,
        child: _initializing
            ? const Center(child: CircularProgressIndicator())
            : controller == null || !controller.value.isInitialized
            ? Text(l10n.cameraUnavailable)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CameraPreview(controller),
                    ),
                  ),
                  if (_recording)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${l10n.recordingVideoNote} · ${((_stopwatch?.elapsedMilliseconds ?? 0) / 1000).ceil()}s',
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.cameraCaptureFailed,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: _recording ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        if (!_initializing && controller?.value.isInitialized == true)
          OutlinedButton.icon(
            onPressed: _busy || _recording ? null : _takePhoto,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(l10n.capturePhoto),
          ),
        if (!_initializing && controller?.value.isInitialized == true)
          FilledButton.icon(
            onPressed: _busy ? null : _toggleVideoNote,
            icon: Icon(_recording ? Icons.stop : Icons.fiber_manual_record),
            label: Text(_recording ? l10n.stopRecording : l10n.recordVideoNote),
          ),
      ],
    );
  }
}
