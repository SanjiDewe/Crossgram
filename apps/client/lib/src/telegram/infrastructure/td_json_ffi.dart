import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'windows_native_library_path.dart';

abstract interface class TdJsonNativePort {
  int createClientId();

  void send(int clientId, String requestJson);

  String? receive(Duration timeout);

  String? execute(String requestJson);
}

typedef _TdCreateClientIdNative = Int32 Function();
typedef _TdCreateClientIdDart = int Function();
typedef _TdSendNative = Void Function(Int32 clientId, Pointer<Utf8> request);
typedef _TdSendDart = void Function(int clientId, Pointer<Utf8> request);
typedef _TdReceiveNative = Pointer<Utf8> Function(Double timeoutSeconds);
typedef _TdReceiveDart = Pointer<Utf8> Function(double timeoutSeconds);
typedef _TdExecuteNative = Pointer<Utf8> Function(Pointer<Utf8> request);
typedef _TdExecuteDart = Pointer<Utf8> Function(Pointer<Utf8> request);

final class FfiTdJsonNativePort implements TdJsonNativePort {
  FfiTdJsonNativePort({DynamicLibrary? library})
    : _library = library ?? _openPlatformLibrary() {
    _createClientId = _library
        .lookupFunction<_TdCreateClientIdNative, _TdCreateClientIdDart>(
          'td_create_client_id',
        );
    _send = _library.lookupFunction<_TdSendNative, _TdSendDart>('td_send');
    _receive = _library.lookupFunction<_TdReceiveNative, _TdReceiveDart>(
      'td_receive',
    );
    _execute = _library.lookupFunction<_TdExecuteNative, _TdExecuteDart>(
      'td_execute',
    );
  }

  final DynamicLibrary _library;
  late final _TdCreateClientIdDart _createClientId;
  late final _TdSendDart _send;
  late final _TdReceiveDart _receive;
  late final _TdExecuteDart _execute;

  @override
  int createClientId() {
    final clientId = _createClientId();
    if (clientId <= 0) {
      throw StateError('TDLib returned an invalid client identifier');
    }
    return clientId;
  }

  @override
  void send(int clientId, String requestJson) {
    if (clientId <= 0) {
      throw ArgumentError.value(clientId, 'clientId', 'must be positive');
    }
    _requireJsonObject(requestJson);
    final request = requestJson.toNativeUtf8();
    try {
      _send(clientId, request);
    } finally {
      malloc.free(request);
    }
  }

  @override
  String? receive(Duration timeout) {
    if (timeout.isNegative || timeout > const Duration(seconds: 10)) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'must be between 0 and 10 seconds',
      );
    }
    final response = _receive(
      timeout.inMicroseconds / Duration.microsecondsPerSecond,
    );
    return response == nullptr ? null : response.toDartString();
  }

  @override
  String? execute(String requestJson) {
    _requireJsonObject(requestJson);
    final request = requestJson.toNativeUtf8();
    try {
      final response = _execute(request);
      return response == nullptr ? null : response.toDartString();
    } finally {
      malloc.free(request);
    }
  }

  static DynamicLibrary _openPlatformLibrary() {
    if (Platform.isAndroid || Platform.isLinux) {
      return DynamicLibrary.open('libtdjson.so');
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open(packagedWindowsLibraryPath('tdjson.dll'));
    }
    if (Platform.isMacOS) {
      return DynamicLibrary.process();
    }
    if (Platform.isIOS) {
      return DynamicLibrary.process();
    }
    throw UnsupportedError('TDLib is not packaged for this platform');
  }

  static void _requireJsonObject(String value) {
    Object? decoded;
    try {
      decoded = jsonDecode(value);
    } on FormatException {
      throw ArgumentError.value(value, 'requestJson', 'must be valid JSON');
    }
    if (decoded is! Map<String, dynamic>) {
      throw ArgumentError.value(value, 'requestJson', 'must be a JSON object');
    }
  }
}
