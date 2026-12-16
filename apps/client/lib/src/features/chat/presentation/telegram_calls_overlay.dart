import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../telegram/domain/telegram_models.dart';
import '../../../telegram/infrastructure/telegram_calls_coordinator.dart';

/// Process-level call surface. It remains visible while the user is on the
/// chat list or another conversation, so an incoming call is not dependent on
/// the currently selected chat.
final class TelegramCallsOverlay extends StatefulWidget {
  const TelegramCallsOverlay({super.key, required this.coordinator});

  final TelegramCallsCoordinator coordinator;

  @override
  State<TelegramCallsOverlay> createState() => _TelegramCallsOverlayState();
}

final class _TelegramCallsOverlayState extends State<TelegramCallsOverlay> {
  StreamSubscription<TelegramCallRuntimeEvent>? _subscription;
  TelegramCall? _call;
  String? _error;
  bool _muted = false;
  bool _busy = false;
  DateTime? _connectedAt;
  Duration _elapsed = Duration.zero;
  int? _nativeState;
  Timer? _durationTimer;
  Timer? _errorTimer;

  @override
  void initState() {
    super.initState();
    _subscription = widget.coordinator.events.listen(_onEvent);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _durationTimer?.cancel();
    _errorTimer?.cancel();
    super.dispose();
  }

  void _onEvent(TelegramCallRuntimeEvent event) {
    final call = event.call;
    if (call != null) {
      if (call.state == TelegramCallState.discarded ||
          call.state == TelegramCallState.error) {
        if (_call?.id == call.id && mounted) {
          _durationTimer?.cancel();
          setState(() {
            _call = null;
            _nativeState = null;
            _connectedAt = null;
            _elapsed = Duration.zero;
            _error = call.state == TelegramCallState.error
                ? 'Telegram ended the call with an error.'
                : null;
          });
          _scheduleErrorDismissal();
        }
        return;
      }
      if (!mounted) return;
      if (_call?.id != call.id) _nativeState = null;
      if (call.state == TelegramCallState.ready &&
          (_call?.id != call.id || _connectedAt == null) &&
          _nativeState == 2) {
        _connectedAt = DateTime.now();
        _durationTimer?.cancel();
        _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          final connectedAt = _connectedAt;
          if (connectedAt == null || !mounted) return;
          setState(() => _elapsed = DateTime.now().difference(connectedAt));
        });
      }
      setState(() {
        _call = call;
        if (call.state != TelegramCallState.error) _error = null;
      });
    }
    if (event.nativeState != null) {
      final nativeState = event.nativeState!;
      if (nativeState == 3 && mounted) {
        setState(() => _error = 'Native call engine reported a failure.');
        _scheduleErrorDismissal();
      }
      if (nativeState == 2 && _connectedAt == null && mounted) {
        _connectedAt = DateTime.now();
        _durationTimer?.cancel();
        _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          final connectedAt = _connectedAt;
          if (connectedAt == null || !mounted) return;
          setState(() => _elapsed = DateTime.now().difference(connectedAt));
        });
      }
      if (mounted) setState(() => _nativeState = nativeState);
    }
    if (event.error != null && mounted) {
      setState(() => _error = event.error);
      _scheduleErrorDismissal();
    }
  }

  void _scheduleErrorDismissal() {
    _errorTimer?.cancel();
    _errorTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _error = null);
    });
  }

  Future<void> _accept() async {
    final call = _call;
    if (call == null || _busy) return;
    await _run(
      () => widget.coordinator.acceptIncoming(
        callId: call.id,
        protocol: TelegramCallsCoordinator.defaultProtocol,
      ),
    );
  }

  Future<void> _reject() async {
    final call = _call;
    if (call == null || _busy) return;
    await _run(() => widget.coordinator.reject(callId: call.id));
  }

  Future<void> _hangUp() async {
    final call = _call;
    if (call == null || _busy) return;
    await _run(() => widget.coordinator.hangUp(callId: call.id));
  }

  Future<void> _toggleMute() async {
    final call = _call;
    if (call == null || _busy) return;
    final next = !_muted;
    await _run(() async {
      await widget.coordinator.setMuted(callId: call.id, muted: next);
      if (mounted) setState(() => _muted = next);
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (mounted) setState(() => _busy = true);
    try {
      await action();
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final call = _call;
    if (call == null && _error == null) return const SizedBox.shrink();
    final incoming =
        call != null &&
        !call.isOutgoing &&
        call.state == TelegramCallState.pending;
    final connected = _nativeState == 2;
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Card(
          margin: const EdgeInsets.all(12),
          elevation: 6,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    incoming
                        ? 'Incoming Telegram call'
                        : connected
                        ? 'Telegram call connected'
                        : call?.state == TelegramCallState.ready
                        ? 'Telegram call connecting'
                        : 'Telegram call',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (call != null) ...[
                    const SizedBox(height: 4),
                    Text('User ${call.userId} · call #${call.id}'),
                    if (connected)
                      Text('Duration ${_formatDuration(_elapsed)}'),
                  ],
                  if (_error case final error?) ...[
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            error,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Dismiss',
                          onPressed: () => setState(() => _error = null),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    children: [
                      if (incoming)
                        FilledButton.icon(
                          onPressed: _busy ? null : _accept,
                          icon: const Icon(Icons.call, size: 18),
                          label: const Text('Accept'),
                        ),
                      if (incoming)
                        TextButton.icon(
                          onPressed: _busy ? null : _reject,
                          icon: const Icon(Icons.call_end, size: 18),
                          label: const Text('Reject'),
                        ),
                      if (connected)
                        TextButton.icon(
                          onPressed: _busy ? null : _toggleMute,
                          icon: Icon(
                            _muted ? Icons.mic_off : Icons.mic,
                            size: 18,
                          ),
                          label: Text(_muted ? 'Unmute' : 'Mute'),
                        ),
                      if (call != null && !incoming)
                        TextButton.icon(
                          onPressed: _busy ? null : _hangUp,
                          icon: const Icon(Icons.call_end, size: 18),
                          label: const Text('End call'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _formatDuration(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
