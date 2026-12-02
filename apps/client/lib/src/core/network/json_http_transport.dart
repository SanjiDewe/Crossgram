import 'dart:convert';
import 'dart:io';

final class JsonHttpResponse {
  const JsonHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final Object? body;
}

abstract interface class JsonHttpTransport {
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  });
}

abstract interface class JsonHttpGetTransport {
  Future<JsonHttpResponse> get({
    required Uri uri,
    required Map<String, String> headers,
  });
}

abstract interface class BinaryHttpTransport {
  Future<JsonHttpResponse> postBytes({
    required Uri uri,
    required Map<String, String> headers,
    required List<int> body,
  });
}

final class IoJsonHttpTransport
    implements JsonHttpTransport, JsonHttpGetTransport, BinaryHttpTransport {
  IoJsonHttpTransport({
    Duration connectionTimeout = const Duration(seconds: 15),
    this._responseTimeout = const Duration(seconds: 45),
    this._maximumResponseBytes = 1024 * 1024,
  }) : _client = HttpClient()..connectionTimeout = connectionTimeout;

  final HttpClient _client;
  final Duration _responseTimeout;
  final int _maximumResponseBytes;

  @override
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    final request = await _client.postUrl(uri);
    headers.forEach(request.headers.set);
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(body));
    return _readResponse(await request.close().timeout(_responseTimeout));
  }

  @override
  Future<JsonHttpResponse> postBytes({
    required Uri uri,
    required Map<String, String> headers,
    required List<int> body,
  }) async {
    final request = await _client.postUrl(uri);
    headers.forEach(request.headers.set);
    request.add(body);
    return _readResponse(await request.close().timeout(_responseTimeout));
  }

  @override
  Future<JsonHttpResponse> get({
    required Uri uri,
    required Map<String, String> headers,
  }) async {
    final request = await _client.getUrl(uri);
    headers.forEach(request.headers.set);
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    return _readResponse(await request.close().timeout(_responseTimeout));
  }

  Future<JsonHttpResponse> _readResponse(HttpClientResponse response) async {
    final bytes = <int>[];
    await for (final chunk in response.timeout(_responseTimeout)) {
      bytes.addAll(chunk);
      if (bytes.length > _maximumResponseBytes) {
        throw const FormatException('JSON response exceeds safe size limit');
      }
    }
    final text = utf8.decode(bytes);
    final decoded = text.isEmpty ? null : jsonDecode(text);
    return JsonHttpResponse(statusCode: response.statusCode, body: decoded);
  }

  void close() => _client.close(force: true);
}
