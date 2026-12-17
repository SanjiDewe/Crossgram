import 'dart:async';

import '../application/telegram_call_port.dart';
import '../application/telegram_client_port.dart';
import '../domain/telegram_models.dart';
import 'telegram_calls_ffi.dart';
import 'telegram_calls_signaling_policy.dart';

final class TelegramCallRuntimeEvent {
  const TelegramCallRuntimeEvent({
    required this.callId,
    this.call,
    this.state,
    this.nativeState,
    this.signalBars,
    this.audioLevel,
    this.remoteMediaState,
    this.remoteBatteryLow,
    this.remotePreferredAspectRatio,
    this.error,
  });

  final int callId;
  final TelegramCall? call;
  final int? state;
  final int? nativeState;
  final int? signalBars;
  final double? audioLevel;
  final ({int audio, int video})? remoteMediaState;
  final bool? remoteBatteryLow;
  final double? remotePreferredAspectRatio;
  final String? error;
}

/// Connects TDLib's call lifecycle and signaling updates to the Windows native
/// tgcalls bridge. A native handle is kept per TDLib call id; no call id is
/// inferred from native callbacks.
final class TelegramCallsCoordinator {
  TelegramCallsCoordinator({
    required TelegramClientPort client,
    TelegramCallPort? callPort,
    TelegramCallsNative? native,
  }) : _client = client,
       _callPort =
           callPort ??
           (client is TelegramCallPort ? client as TelegramCallPort : null),
       _native = native ?? TelegramCallsNative.tryLoad();

  static const _supportedVersions = <String>[
    '14.0.0',
    '13.0.0',
    '12.0.0',
    '11.0.0',
    '10.0.0',
    '9.0.0',
    '8.0.0',
    '7.0.0',
  ];

  /// Capability set sent to TDLib for createCall/acceptCall. The actual
  /// negotiated protocol and servers still come from TDLib callStateReady.
  static const defaultProtocol = TelegramCallProtocol(
    udpP2p: true,
    udpReflector: true,
    minLayer: 65,
    maxLayer: 92,
    libraryVersions: _supportedVersions,
  );

  final TelegramClientPort _client;
  final TelegramCallPort? _callPort;
  final TelegramCallsNative? _native;
  final _events = StreamController<TelegramCallRuntimeEvent>.broadcast();
  final _active = <int, _ActiveCall>{};
  final _signalingBudgets = <int, TelegramCallsSignalingBudget>{};
  StreamSubscription<TelegramUpdate>? _updates;
  bool _started = false;
  bool _closed = false;

  Stream<TelegramCallRuntimeEvent> get events => _events.stream;

  bool get isAvailable => _native != null && _callPort != null;

  Future<void> start() async {
    if (_closed) throw StateError('Telegram Calls coordinator is closed');
    if (_started) return;
    if (!isAvailable) {
      throw StateError(
        'Telegram Calls requires the Windows native bridge and TDLib call port',
      );
    }
    _updates = _client.updates.listen(_onUpdate);
    _started = true;
  }

  Future<int> createOutgoing({
    required int userId,
    required TelegramCallProtocol protocol,
    bool isVideo = false,
  }) async {
    final port = _requireCallPort();
    return port.createCall(
      userId: userId,
      protocol: protocol,
      isVideo: isVideo,
    );
  }

  Future<void> acceptIncoming({
    required int callId,
    required TelegramCallProtocol protocol,
  }) => _requireCallPort().acceptCall(callId: callId, protocol: protocol);

  Future<void> reject({required int callId}) =>
      _requireCallPort().discardCall(callId: callId);

  Future<void> hangUp({required int callId}) =>
      _requireCallPort().discardCall(callId: callId);

  Future<void> setMuted({required int callId, required bool muted}) async {
    final active = _active[callId];
    if (active == null) throw StateError('No native call for id $callId');
    _checkNativeResult(active.native.setMuted(muted), 'setMuted');
  }

  Future<void> setAudioInputDevice({
    required int callId,
    required String deviceId,
  }) async {
    final active = _requireActive(callId);
    _checkNativeResult(
      active.native.setAudioInputDevice(deviceId),
      'setAudioInputDevice',
    );
  }

  Future<void> setAudioOutputDevice({
    required int callId,
    required String deviceId,
  }) async {
    final active = _requireActive(callId);
    _checkNativeResult(
      active.native.setAudioOutputDevice(deviceId),
      'setAudioOutputDevice',
    );
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _updates?.cancel();
    for (final call in _active.values.toList(growable: false)) {
      await call.close();
    }
    _active.clear();
    for (final budget in _signalingBudgets.values) {
      budget.clear();
    }
    _signalingBudgets.clear();
    _native?.shutdown();
    await _events.close();
  }

  void _onUpdate(TelegramUpdate update) {
    if (_closed) return;
    if (update is TelegramCallSignalingUpdate) {
      final budget = _signalingBudgets[update.callId];
      if (budget == null ||
          !budget.acceptRate(DateTime.now().toUtc()) ||
          !TelegramCallsSignalingPolicy.acceptsDecodedLength(
            update.data.length,
          )) {
        _emit(
          TelegramCallRuntimeEvent(
            callId: update.callId,
            error: 'Inbound signaling rejected by size or rate limit',
          ),
        );
        return;
      }
      final active = _active[update.callId];
      if (active == null) {
        if (!budget.enqueue(update.data)) {
          _emit(
            TelegramCallRuntimeEvent(
              callId: update.callId,
              error: 'Inbound signaling queue is full',
            ),
          );
        }
        return;
      }
      _deliverSignaling(update.callId, active, update.data);
      return;
    }
    if (update is! TelegramCallUpdate) return;
    final call = update.call;
    if (_isTerminal(call.state)) {
      final active = _active.remove(call.id);
      _signalingBudgets.remove(call.id)?.clear();
      if (active != null) unawaited(active.close());
      _emit(
        TelegramCallRuntimeEvent(
          callId: call.id,
          call: call,
          state: call.state.index,
        ),
      );
      return;
    }
    _emit(
      TelegramCallRuntimeEvent(
        callId: call.id,
        call: call,
        state: call.state.index,
      ),
    );
    _signalingBudgets.putIfAbsent(call.id, TelegramCallsSignalingBudget.new);
    if (call.state == TelegramCallState.ready) {
      unawaited(_ensureNativeCall(call));
    }
  }

  Future<void> _ensureNativeCall(TelegramCall call) async {
    if (_active.containsKey(call.id)) return;
    final native = _native;
    if (native == null || call.protocol == null) return;
    try {
      final version = _selectVersion(call.protocol!.libraryVersions);
      final nativeCall = native.create(
        version: version,
        protocol: call.protocol!,
        servers: call.servers,
        encryptionKey: call.encryptionKey,
        outgoing: call.isOutgoing,
        enableP2p: call.allowP2p,
        customParameters: call.customParameters ?? '',
      );
      if (_closed || !_signalingBudgets.containsKey(call.id)) {
        await nativeCall.dispose();
        return;
      }
      final active = _ActiveCall(nativeCall);
      _active[call.id] = active;
      active.stateSubscription = nativeCall.states.listen(
        (state) => _emit(
          TelegramCallRuntimeEvent(callId: call.id, nativeState: state),
        ),
      );
      active.signalBarsSubscription = nativeCall.signalBars.listen(
        (bars) =>
            _emit(TelegramCallRuntimeEvent(callId: call.id, signalBars: bars)),
      );
      active.audioSubscription = nativeCall.audioLevels.listen(
        (level) =>
            _emit(TelegramCallRuntimeEvent(callId: call.id, audioLevel: level)),
      );
      active.remoteMediaSubscription = nativeCall.remoteMediaStates.listen(
        (state) => _emit(
          TelegramCallRuntimeEvent(callId: call.id, remoteMediaState: state),
        ),
      );
      active.remoteBatterySubscription = nativeCall.remoteBatteryLevels.listen(
        (low) => _emit(
          TelegramCallRuntimeEvent(callId: call.id, remoteBatteryLow: low),
        ),
      );
      active.remoteAspectRatioSubscription = nativeCall.remoteAspectRatios
          .listen(
            (ratio) => _emit(
              TelegramCallRuntimeEvent(
                callId: call.id,
                remotePreferredAspectRatio: ratio,
              ),
            ),
          );
      active.errorSubscription = nativeCall.errors.listen(
        (error) =>
            _emit(TelegramCallRuntimeEvent(callId: call.id, error: error)),
      );
      active.signalingSubscription = nativeCall.signalingData.listen((data) {
        final budget = _signalingBudgets[call.id];
        if (budget == null ||
            !budget.acceptRate(DateTime.now().toUtc()) ||
            !TelegramCallsSignalingPolicy.acceptsDecodedLength(data.length)) {
          _emit(
            TelegramCallRuntimeEvent(
              callId: call.id,
              error: 'Outbound signaling rejected by size or rate limit',
            ),
          );
          return;
        }
        unawaited(_sendSignaling(call.id, data));
      });
      while (true) {
        final data = _signalingBudgets[call.id]?.take();
        if (data == null) break;
        _deliverSignaling(call.id, active, data);
      }
    } on Object catch (error) {
      _emit(TelegramCallRuntimeEvent(callId: call.id, error: '$error'));
    }
  }

  void _deliverSignaling(int callId, _ActiveCall active, List<int> data) {
    final result = active.native.receiveSignalingData(data);
    if (result != 0) {
      _emit(
        TelegramCallRuntimeEvent(
          callId: callId,
          error: 'Native signaling receive failed: $result',
        ),
      );
    }
  }

  String _selectVersion(List<String> offered) {
    for (final version in _supportedVersions) {
      if (offered.contains(version)) return version;
    }
    throw StateError(
      'TDLib offered no tgcalls-compatible version: ${offered.join(', ')}',
    );
  }

  Future<void> _sendSignaling(int callId, List<int> data) async {
    try {
      await _requireCallPort().sendCallSignalingData(
        callId: callId,
        data: data,
      );
    } on Object catch (error) {
      _emit(
        TelegramCallRuntimeEvent(
          callId: callId,
          error: 'TDLib signaling send failed: $error',
        ),
      );
    }
  }

  TelegramCallPort _requireCallPort() =>
      _callPort ?? (throw StateError('TDLib call port is unavailable'));

  _ActiveCall _requireActive(int callId) =>
      _active[callId] ?? (throw StateError('No native call for id $callId'));

  void _emit(TelegramCallRuntimeEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  static bool _isTerminal(TelegramCallState state) =>
      state == TelegramCallState.discarded || state == TelegramCallState.error;

  static void _checkNativeResult(int result, String operation) {
    if (result != 0) throw StateError('$operation failed: $result');
  }
}

final class _ActiveCall {
  _ActiveCall(this.native);

  final TelegramCallsNativeCall native;
  StreamSubscription<int>? stateSubscription;
  StreamSubscription<int>? signalBarsSubscription;
  StreamSubscription<double>? audioSubscription;
  StreamSubscription<({int audio, int video})>? remoteMediaSubscription;
  StreamSubscription<bool>? remoteBatterySubscription;
  StreamSubscription<double>? remoteAspectRatioSubscription;
  StreamSubscription<String>? errorSubscription;
  StreamSubscription<List<int>>? signalingSubscription;

  Future<void> close() async {
    await stateSubscription?.cancel();
    await signalBarsSubscription?.cancel();
    await audioSubscription?.cancel();
    await remoteMediaSubscription?.cancel();
    await remoteBatterySubscription?.cancel();
    await remoteAspectRatioSubscription?.cancel();
    await errorSubscription?.cancel();
    await signalingSubscription?.cancel();
    await native.dispose();
  }
}
