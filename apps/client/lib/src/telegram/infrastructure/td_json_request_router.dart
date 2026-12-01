import 'dart:async';
import 'dart:convert';

import 'td_json_ffi.dart';

final class TdJsonProtocolException implements Exception {
  const TdJsonProtocolException(this.code);

  final String code;
}

final class TdJsonRequestRouter {
  TdJsonRequestRouter(this._native) : clientId = _native.createClientId();

  final TdJsonNativePort _native;
  final int clientId;
  final _updates = StreamController<Map<String, dynamic>>.broadcast();
  final _pending = <String, Completer<Map<String, dynamic>>>{};

  int _sequence = 0;
  bool _closed = false;

  Stream<Map<String, dynamic>> get updates => _updates.stream;

  Future<Map<String, dynamic>> send(Map<String, dynamic> request) {
    if (_closed) {
      throw StateError('TDLib request router is closed');
    }
    if (request['@extra'] != null || request['@client_id'] != null) {
      throw ArgumentError('TDLib request correlation fields are router-owned');
    }
    final extra = 'sanovabase-${++_sequence}';
    final completer = Completer<Map<String, dynamic>>();
    _pending[extra] = completer;
    try {
      _native.send(clientId, jsonEncode({...request, '@extra': extra}));
    } on Object {
      _pending.remove(extra);
      rethrow;
    }
    return completer.future;
  }

  bool routeNext({Duration timeout = Duration.zero}) {
    if (_closed) {
      return false;
    }
    final responseJson = _native.receive(timeout);
    if (responseJson == null) {
      return false;
    }
    final response = _decodeObject(responseJson);
    final responseClientId = response['@client_id'];
    if (responseClientId != null && responseClientId != clientId) {
      return true;
    }
    final extra = response['@extra'];
    final completer = extra is String ? _pending.remove(extra) : null;
    if (completer != null) {
      completer.complete(response);
    } else {
      _updates.add(response);
    }
    return true;
  }

  Map<String, dynamic>? execute(Map<String, dynamic> request) {
    if (_closed) {
      throw StateError('TDLib request router is closed');
    }
    final response = _native.execute(jsonEncode(request));
    return response == null ? null : _decodeObject(response);
  }

  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    const error = TdJsonProtocolException('router_closed');
    for (final completer in _pending.values) {
      completer.completeError(error);
    }
    _pending.clear();
    await _updates.close();
  }

  static Map<String, dynamic> _decodeObject(String value) {
    Object? decoded;
    try {
      decoded = jsonDecode(value);
    } on FormatException {
      throw const TdJsonProtocolException('invalid_json');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('response_not_object');
    }
    return decoded;
  }
}
