import 'dart:async';
import 'dart:collection';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import '../domain/telegram_models.dart';
import 'telegram_calls_signaling_policy.dart';
import 'windows_native_library_path.dart';

/// Thin Windows binding for the verified `tg_calls_native.dll` artifact.
///
/// The native library owns tgcalls/WebRTC state. Dart owns only the UTF-8
/// descriptor memory and releases it after `tg_calls_create` returns.
final class TelegramCallsNative {
  TelegramCallsNative._(this._library) {
    _engineInit = _library.lookupFunction<Int32 Function(), int Function()>(
      'tg_calls_engine_init',
    );
    _engineShutdown = _library.lookupFunction<Void Function(), void Function()>(
      'tg_calls_engine_shutdown',
    );
    _create = _library
        .lookupFunction<
          Pointer<Void> Function(
            Pointer<TgCallsDescriptor>,
            Pointer<TgCallsCallbacks>,
          ),
          Pointer<Void> Function(
            Pointer<TgCallsDescriptor>,
            Pointer<TgCallsCallbacks>,
          )
        >('tg_calls_create');
    _receive = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>, Pointer<Uint8>, Uint32),
          int Function(Pointer<Void>, Pointer<Uint8>, int)
        >('tg_calls_receive_signaling_data');
    _mute = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>, Int32),
          int Function(Pointer<Void>, int)
        >('tg_calls_set_muted');
    _setInputDevice = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>, Pointer<Utf8>),
          int Function(Pointer<Void>, Pointer<Utf8>)
        >('tg_calls_set_audio_input_device');
    _setOutputDevice = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>, Pointer<Utf8>),
          int Function(Pointer<Void>, Pointer<Utf8>)
        >('tg_calls_set_audio_output_device');
    _setDucking = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>, Int32),
          int Function(Pointer<Void>, int)
        >('tg_calls_set_output_ducking');
    _setGainControl = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>, Int32),
          int Function(Pointer<Void>, int)
        >('tg_calls_set_output_gain_control');
    _destroy = _library
        .lookupFunction<
          Int32 Function(Pointer<Void>),
          int Function(Pointer<Void>)
        >('tg_calls_destroy');
  }

  final DynamicLibrary _library;
  late final int Function() _engineInit;
  late final void Function() _engineShutdown;
  late final Pointer<Void> Function(
    Pointer<TgCallsDescriptor>,
    Pointer<TgCallsCallbacks>,
  )
  _create;
  late final int Function(Pointer<Void>, Pointer<Uint8>, int) _receive;
  late final int Function(Pointer<Void>, int) _mute;
  late final int Function(Pointer<Void>, Pointer<Utf8>) _setInputDevice;
  late final int Function(Pointer<Void>, Pointer<Utf8>) _setOutputDevice;
  late final int Function(Pointer<Void>, int) _setDucking;
  late final int Function(Pointer<Void>, int) _setGainControl;
  late final int Function(Pointer<Void>) _destroy;

  static TelegramCallsNative? tryLoad() {
    if (!Platform.isWindows) return null;
    try {
      final library = DynamicLibrary.open(
        packagedWindowsLibraryPath('tg_calls_native.dll'),
      );
      final native = TelegramCallsNative._(library);
      if (native._engineInit() != 0) return null;
      return native;
    } on Object {
      return null;
    }
  }

  TelegramCallsNativeCall create({
    required String version,
    required TelegramCallProtocol protocol,
    required List<TelegramCallServer> servers,
    required List<int> encryptionKey,
    required bool outgoing,
    bool enableP2p = true,
    String customParameters = '',
  }) {
    if (encryptionKey.length != 256) {
      throw ArgumentError.value(
        encryptionKey.length,
        'encryptionKey',
        'must contain exactly 256 bytes',
      );
    }
    final call = TelegramCallsNativeCall._(this);
    return using((Arena arena) {
      final versionPtr = version.toNativeUtf8(allocator: arena);
      final customPtr = customParameters.toNativeUtf8(allocator: arena);
      final keyPtr = arena<Uint8>(encryptionKey.length);
      keyPtr.asTypedList(encryptionKey.length).setAll(0, encryptionKey);
      final descriptor = arena<TgCallsDescriptor>();
      final protocolPtr = arena<TgCallsProtocol>();
      final callbacks = arena<TgCallsCallbacks>();
      final versions = arena<Pointer<Utf8>>(protocol.libraryVersions.length);
      for (var i = 0; i < protocol.libraryVersions.length; i++) {
        versions[i] = protocol.libraryVersions[i].toNativeUtf8(
          allocator: arena,
        );
      }
      protocolPtr.ref
        ..udpP2p = protocol.udpP2p ? 1 : 0
        ..udpReflector = protocol.udpReflector ? 1 : 0
        ..minLayer = protocol.minLayer
        ..maxLayer = protocol.maxLayer
        ..libraryVersions = versions
        ..libraryVersionCount = protocol.libraryVersions.length;
      final nativeServers = arena<TgCallsServer>(servers.length);
      for (var i = 0; i < servers.length; i++) {
        final server = servers[i];
        final peerTag = server.peerTag ?? const <int>[];
        final peerTagPtr = peerTag.isEmpty
            ? nullptr
            : arena<Uint8>(peerTag.length);
        if (peerTagPtr != nullptr) {
          peerTagPtr.asTypedList(peerTag.length).setAll(0, peerTag);
        }
        nativeServers[i]
          ..id = server.id
          ..ipAddress = server.ipAddress.toNativeUtf8(allocator: arena)
          ..ipv6Address = server.ipv6Address.toNativeUtf8(allocator: arena)
          ..port = server.port
          ..kind = server.kind == TelegramCallServerKind.webrtc ? 1 : 0
          ..peerTag = peerTagPtr
          ..peerTagSize = peerTag.length
          ..isTcp = server.isTcp ? 1 : 0
          ..username =
              server.username?.toNativeUtf8(allocator: arena) ?? nullptr
          ..password =
              server.password?.toNativeUtf8(allocator: arena) ?? nullptr
          ..supportsTurn = server.supportsTurn ? 1 : 0
          ..supportsStun = server.supportsStun ? 1 : 0;
      }
      callbacks.ref
        ..stateUpdated = call._stateCallback.nativeFunction
        ..signalBarsUpdated = call._signalBarsCallback.nativeFunction
        ..audioLevelUpdated = call._audioCallback.nativeFunction
        ..remoteMediaStateUpdated =
            call._remoteMediaStateCallback.nativeFunction
        ..remoteBatteryLevelUpdated = call._remoteBatteryCallback.nativeFunction
        ..remotePreferredAspectRatioUpdated =
            call._remoteAspectRatioCallback.nativeFunction
        ..signalingDataEmitted = call._signalingCallback.nativeFunction
        ..error = call._errorCallback.nativeFunction
        ..userData = nullptr;
      descriptor.ref
        ..version = versionPtr
        ..protocol = protocolPtr
        ..servers = nativeServers
        ..serverCount = servers.length
        ..encryptionKey = keyPtr
        ..encryptionKeySize = encryptionKey.length
        ..isOutgoing = outgoing ? 1 : 0
        ..enableP2p = enableP2p ? 1 : 0
        ..initializationTimeoutSeconds = 15
        ..receiveTimeoutSeconds = 20
        ..customParameters = customPtr
        ..audioInputDeviceId = nullptr
        ..audioOutputDeviceId = nullptr;
      call._handle = _create(descriptor, callbacks);
      if (call._handle == nullptr) {
        throw StateError('tg_calls_create returned a null handle');
      }
      return call;
    });
  }

  int setAudioInputDevice(TelegramCallsNativeCall call, String id) => using(
    (Arena arena) =>
        _setInputDevice(call._handle, id.toNativeUtf8(allocator: arena)),
  );

  int setAudioOutputDevice(TelegramCallsNativeCall call, String id) => using(
    (Arena arena) =>
        _setOutputDevice(call._handle, id.toNativeUtf8(allocator: arena)),
  );

  int setOutputDucking(TelegramCallsNativeCall call, bool enabled) =>
      _setDucking(call._handle, enabled ? 1 : 0);

  int setOutputGainControl(TelegramCallsNativeCall call, bool enabled) =>
      _setGainControl(call._handle, enabled ? 1 : 0);

  void shutdown() => _engineShutdown();
}

final class TelegramCallsNativeCall {
  TelegramCallsNativeCall._(this._owner) {
    _signaling = StreamController<List<int>>.broadcast(
      onListen: _drainPendingSignaling,
    );
    _stateCallback = NativeCallable<TgCallsStateCallback>.listener((
      Pointer<Void> _,
      int state,
    ) {
      if (_disposed) return;
      _states.add(state);
    });
    _signalBarsCallback = NativeCallable<TgCallsSignalBarsCallback>.listener((
      Pointer<Void> _,
      int bars,
    ) {
      if (_disposed) return;
      _signalBars.add(bars);
    });
    _audioCallback = NativeCallable<TgCallsAudioCallback>.listener((
      Pointer<Void> _,
      double level,
    ) {
      if (_disposed) return;
      _audioLevels.add(level);
    });
    _remoteMediaStateCallback =
        NativeCallable<TgCallsRemoteMediaStateCallback>.listener((
          Pointer<Void> _,
          int audio,
          int video,
        ) {
          if (_disposed) return;
          _remoteMediaStates.add((audio: audio, video: video));
        });
    _remoteBatteryCallback =
        NativeCallable<TgCallsRemoteBatteryCallback>.listener((
          Pointer<Void> _,
          int isLow,
        ) {
          if (_disposed) return;
          _remoteBatteryLevels.add(isLow != 0);
        });
    _remoteAspectRatioCallback =
        NativeCallable<TgCallsRemoteAspectRatioCallback>.listener((
          Pointer<Void> _,
          double ratio,
        ) {
          if (_disposed) return;
          _remoteAspectRatios.add(ratio);
        });
    _signalingCallback = NativeCallable<TgCallsSignalingCallback>.listener((
      Pointer<Void> _,
      Pointer<Uint8> data,
      int size,
    ) {
      if (_disposed) return;
      if (data == nullptr ||
          size == 0 ||
          !TelegramCallsSignalingPolicy.acceptsDecodedLength(size)) {
        return;
      }
      final payload = data.asTypedList(size).toList(growable: false);
      if (_signaling.hasListener) {
        _signaling.add(payload);
      } else if (_pendingSignaling.length <
              TelegramCallsSignalingPolicy.maxPendingMessages &&
          _pendingSignalingBytes + payload.length <=
              TelegramCallsSignalingPolicy.maxPendingBytes) {
        _pendingSignaling.addLast(payload);
        _pendingSignalingBytes += payload.length;
      }
    });
    _errorCallback = NativeCallable<TgCallsErrorCallback>.listener((
      Pointer<Void> _,
      Pointer<Utf8> message,
    ) {
      if (_disposed) return;
      _errors.add(
        message == nullptr
            ? 'Unknown native calls error'
            : message.cast<Utf8>().toDartString(),
      );
    });
  }

  final TelegramCallsNative _owner;
  late Pointer<Void> _handle;
  late final NativeCallable<TgCallsStateCallback> _stateCallback;
  late final NativeCallable<TgCallsSignalBarsCallback> _signalBarsCallback;
  late final NativeCallable<TgCallsAudioCallback> _audioCallback;
  late final NativeCallable<TgCallsRemoteMediaStateCallback>
  _remoteMediaStateCallback;
  late final NativeCallable<TgCallsRemoteBatteryCallback>
  _remoteBatteryCallback;
  late final NativeCallable<TgCallsRemoteAspectRatioCallback>
  _remoteAspectRatioCallback;
  late final NativeCallable<TgCallsSignalingCallback> _signalingCallback;
  late final NativeCallable<TgCallsErrorCallback> _errorCallback;
  final _states = StreamController<int>.broadcast();
  final _signalBars = StreamController<int>.broadcast();
  final _audioLevels = StreamController<double>.broadcast();
  final _remoteMediaStates =
      StreamController<({int audio, int video})>.broadcast();
  final _remoteBatteryLevels = StreamController<bool>.broadcast();
  final _remoteAspectRatios = StreamController<double>.broadcast();
  late final StreamController<List<int>> _signaling;
  final Queue<List<int>> _pendingSignaling = Queue<List<int>>();
  int _pendingSignalingBytes = 0;
  final _errors = StreamController<String>.broadcast();
  bool _disposed = false;

  Stream<int> get states => _states.stream;
  Stream<int> get signalBars => _signalBars.stream;
  Stream<double> get audioLevels => _audioLevels.stream;
  Stream<({int audio, int video})> get remoteMediaStates =>
      _remoteMediaStates.stream;
  Stream<bool> get remoteBatteryLevels => _remoteBatteryLevels.stream;
  Stream<double> get remoteAspectRatios => _remoteAspectRatios.stream;
  Stream<List<int>> get signalingData => _signaling.stream;
  Stream<String> get errors => _errors.stream;

  void _drainPendingSignaling() {
    while (_pendingSignaling.isNotEmpty && !_disposed) {
      final payload = _pendingSignaling.removeFirst();
      _pendingSignalingBytes -= payload.length;
      _signaling.add(payload);
    }
  }

  int setMuted(bool muted) {
    if (_disposed) return -1;
    return _owner._mute(_handle, muted ? 1 : 0);
  }

  int setAudioInputDevice(String id) {
    if (_disposed) return -1;
    return _owner.setAudioInputDevice(this, id);
  }

  int setAudioOutputDevice(String id) {
    if (_disposed) return -1;
    return _owner.setAudioOutputDevice(this, id);
  }

  int setOutputDucking(bool enabled) {
    if (_disposed) return -1;
    return _owner.setOutputDucking(this, enabled);
  }

  int setOutputGainControl(bool enabled) {
    if (_disposed) return -1;
    return _owner.setOutputGainControl(this, enabled);
  }

  int receiveSignalingData(List<int> data) {
    if (_disposed) return -1;
    if (!TelegramCallsSignalingPolicy.acceptsDecodedLength(data.length)) {
      return -2;
    }
    final pointer = calloc<Uint8>(data.length);
    try {
      pointer.asTypedList(data.length).setAll(0, data);
      return _owner._receive(_handle, pointer, data.length);
    } finally {
      calloc.free(pointer);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _pendingSignaling.clear();
    _pendingSignalingBytes = 0;
    _owner._destroy(_handle);
    _stateCallback.close();
    _signalBarsCallback.close();
    _audioCallback.close();
    _remoteMediaStateCallback.close();
    _remoteBatteryCallback.close();
    _remoteAspectRatioCallback.close();
    _signalingCallback.close();
    _errorCallback.close();
    await Future.wait([
      _states.close(),
      _signalBars.close(),
      _audioLevels.close(),
      _remoteMediaStates.close(),
      _remoteBatteryLevels.close(),
      _remoteAspectRatios.close(),
      _signaling.close(),
      _errors.close(),
    ]);
  }
}

typedef TgCallsStateCallback = Void Function(Pointer<Void>, Int32);
typedef TgCallsSignalBarsCallback = Void Function(Pointer<Void>, Int32);
typedef TgCallsAudioCallback = Void Function(Pointer<Void>, Float);
typedef TgCallsRemoteMediaStateCallback = Void Function(
  Pointer<Void>,
  Int32,
  Int32,
);
typedef TgCallsRemoteBatteryCallback = Void Function(Pointer<Void>, Int32);
typedef TgCallsRemoteAspectRatioCallback = Void Function(Pointer<Void>, Float);
typedef TgCallsSignalingCallback = Void Function(
  Pointer<Void>,
  Pointer<Uint8>,
  Uint32,
);
typedef TgCallsErrorCallback = Void Function(Pointer<Void>, Pointer<Utf8>);

final class TgCallsProtocol extends Struct {
  @Int32()
  external int udpP2p;
  @Int32()
  external int udpReflector;
  @Int32()
  external int minLayer;
  @Int32()
  external int maxLayer;
  external Pointer<Pointer<Utf8>> libraryVersions;
  @Uint32()
  external int libraryVersionCount;
}

final class TgCallsServer extends Struct {
  @Int64()
  external int id;
  external Pointer<Utf8> ipAddress;
  external Pointer<Utf8> ipv6Address;
  @Uint16()
  external int port;
  @Int32()
  external int kind;
  external Pointer<Uint8> peerTag;
  @Uint32()
  external int peerTagSize;
  @Int32()
  external int isTcp;
  external Pointer<Utf8> username;
  external Pointer<Utf8> password;
  @Int32()
  external int supportsTurn;
  @Int32()
  external int supportsStun;
}

final class TgCallsDescriptor extends Struct {
  external Pointer<Utf8> version;
  external Pointer<TgCallsProtocol> protocol;
  external Pointer<TgCallsServer> servers;
  @Uint32()
  external int serverCount;
  external Pointer<Uint8> encryptionKey;
  @Uint32()
  external int encryptionKeySize;
  @Int32()
  external int isOutgoing;
  @Int32()
  external int enableP2p;
  @Double()
  external double initializationTimeoutSeconds;
  @Double()
  external double receiveTimeoutSeconds;
  external Pointer<Utf8> customParameters;
  external Pointer<Utf8> audioInputDeviceId;
  external Pointer<Utf8> audioOutputDeviceId;
}

final class TgCallsCallbacks extends Struct {
  external Pointer<NativeFunction<TgCallsStateCallback>> stateUpdated;
  external Pointer<NativeFunction<TgCallsSignalBarsCallback>> signalBarsUpdated;
  external Pointer<NativeFunction<TgCallsAudioCallback>> audioLevelUpdated;
  external Pointer<NativeFunction<TgCallsRemoteMediaStateCallback>>
  remoteMediaStateUpdated;
  external Pointer<NativeFunction<TgCallsRemoteBatteryCallback>>
  remoteBatteryLevelUpdated;
  external Pointer<NativeFunction<TgCallsRemoteAspectRatioCallback>>
  remotePreferredAspectRatioUpdated;
  external Pointer<NativeFunction<TgCallsSignalingCallback>>
  signalingDataEmitted;
  external Pointer<NativeFunction<TgCallsErrorCallback>> error;
  external Pointer<Void> userData;
}
