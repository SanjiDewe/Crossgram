import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/scheduler.dart';

import '../../../l10n/app_localizations_context.dart';

class InlineAudioPlayer extends StatefulWidget {
  const InlineAudioPlayer({super.key, required this.path});

  final String path;

  @override
  State<InlineAudioPlayer> createState() => _InlineAudioPlayerState();
}

void _safeStateUpdate({
  required bool Function() isMounted,
  required void Function(VoidCallback) apply,
  required VoidCallback update,
}) {
  if (!isMounted()) return;
  final phase = SchedulerBinding.instance.schedulerPhase;
  if (phase == SchedulerPhase.idle ||
      phase == SchedulerPhase.postFrameCallbacks) {
    apply(update);
    return;
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (isMounted()) apply(update);
  });
}

class _InlineAudioPlayerState extends State<InlineAudioPlayer> {
  late final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _stateSubscription;
  StreamSubscription<void>? _completeSubscription;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  PlayerState _state = PlayerState.stopped;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _positionSubscription = _player.onPositionChanged.listen((value) {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _position = value,
      );
    });
    _durationSubscription = _player.onDurationChanged.listen((value) {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _duration = value,
      );
    });
    _stateSubscription = _player.onPlayerStateChanged.listen((value) {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _state = value,
      );
    });
    _completeSubscription = _player.onPlayerComplete.listen((_) {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _position = _duration,
      );
    });
  }

  @override
  void dispose() {
    unawaited(_positionSubscription?.cancel());
    unawaited(_durationSubscription?.cancel());
    unawaited(_stateSubscription?.cancel());
    unawaited(_completeSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_state == PlayerState.playing) {
        await _player.pause();
        return;
      }
      if (_state == PlayerState.paused) {
        await _player.resume();
        return;
      }
      await _player.setSourceDeviceFile(widget.path);
      await _player.resume();
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _failed = false,
      );
    } on Object {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _failed = true,
      );
    }
  }

  Future<void> _seek(double value) async {
    final target = Duration(milliseconds: value.round());
    try {
      await _player.seek(target);
    } on Object {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _failed = true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = _duration.inMilliseconds.toDouble();
    final positionMs = _position.inMilliseconds.clamp(0, totalMs.toInt());
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: _state == PlayerState.playing
                ? appLocalizationsOf(context).pauseAudio
                : appLocalizationsOf(context).playAudio,
            onPressed: _toggle,
            icon: Icon(
              _state == PlayerState.playing ? Icons.pause : Icons.play_arrow,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 5,
                      ),
                    ),
                    child: Slider(
                      value: positionMs.toDouble(),
                      max: totalMs <= 0 ? 1 : totalMs,
                      onChanged: totalMs <= 0 ? null : _seek,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(_position)),
                      Text(_formatDuration(_duration)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_failed)
            Flexible(
              child: Text(
                appLocalizationsOf(context).mediaPlaybackUnavailable,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
        ],
      ),
    );
  }
}

class InlineVideoPlayer extends StatefulWidget {
  const InlineVideoPlayer({
    super.key,
    required this.path,
    this.autoplay = true,
  });

  final String path;
  final bool autoplay;

  @override
  State<InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<InlineVideoPlayer> {
  late final VideoPlayerController _controller = VideoPlayerController.file(
    File(widget.path),
  );
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      if (widget.autoplay) {
        await _controller.play();
      }
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () {},
      );
    } on Object {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _failed = true,
      );
    }
  }

  Future<void> _togglePlayback() async {
    try {
      if (_controller.value.isPlaying) {
        await _controller.pause();
      } else {
        await _controller.play();
      }
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () {},
      );
    } on Object {
      _safeStateUpdate(
        isMounted: () => mounted,
        apply: setState,
        update: () => _failed = true,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Material(
        color: Colors.black,
        child: SizedBox(
          width: 360,
          child: _failed
              ? const SizedBox(
                  height: 200,
                  child: Center(
                    child: Icon(Icons.video_file_outlined, color: Colors.white),
                  ),
                )
              : !_controller.value.isInitialized
              ? const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                )
              : AspectRatio(
                  aspectRatio: _controller.value.aspectRatio,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VideoPlayer(_controller),
                      IconButton.filledTonal(
                        onPressed: _togglePlayback,
                        icon: Icon(
                          _controller.value.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                        ),
                      ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 0,
                        child: VideoProgressIndicator(
                          _controller,
                          allowScrubbing: true,
                          colors: VideoProgressColors(
                            playedColor: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

String _formatDuration(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
