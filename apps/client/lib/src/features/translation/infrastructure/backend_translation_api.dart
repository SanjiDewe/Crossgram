import '../../../core/network/json_http_transport.dart';
import '../../../core/security/authenticated_request_signer.dart';
import '../../chat/domain/chat_id.dart';
import '../application/translation_api_port.dart';

final class BackendTranslationApiError implements Exception {
  const BackendTranslationApiError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendTranslationApiError($code, $statusCode)';
}

final class BackendTranslationApi implements TranslationApiPort {
  BackendTranslationApi({
    required Uri baseUri,
    required this._transport,
    required this._signer,
  }) : _baseUri = _validatedBaseUri(baseUri);

  final Uri _baseUri;
  final JsonHttpTransport _transport;
  final AuthenticatedRequestSigner _signer;

  @override
  Future<TranslationApiResult> translate({
    required String requestKey,
    required ChatId chatId,
    required String sourceText,
    required String targetLanguage,
  }) async {
    if (requestKey.trim().isEmpty || requestKey.length > 128) {
      throw ArgumentError.value(
        requestKey,
        'requestKey',
        'must be 1-128 characters',
      );
    }
    if (sourceText.isEmpty || sourceText.length > 4000) {
      throw ArgumentError.value(
        sourceText.length,
        'sourceText',
        'must be 1-4000 characters',
      );
    }
    if (targetLanguage.trim().isEmpty) {
      throw ArgumentError.value(
        targetLanguage,
        'targetLanguage',
        'must not be blank',
      );
    }

    const target = '/v1/translation/requests';
    final auth = await _signer.authorize(method: 'POST', target: target);
    final response = await _transport.post(
      uri: _resolveTarget(target),
      headers: {'Authorization': 'DPoP ${auth.accessToken}'},
      body: {
        'request_key': requestKey,
        'source_text': sourceText,
        'target_language': targetLanguage,
        'source_language': 'auto',
        'proof': auth.proof,
      },
    );
    if (response.statusCode != 200) {
      throw BackendTranslationApiError(
        'translation_request_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _objectBody(response.body);
    final responseKey = body['request_key'];
    final translatedText = body['translated_text'];
    final sourceCharacters = body['source_characters'];
    if (responseKey != requestKey ||
        translatedText is! String ||
        translatedText.trim().isEmpty ||
        sourceCharacters is! int ||
        sourceCharacters < 0) {
      throw const BackendTranslationApiError('invalid_translation_response');
    }
    return TranslationApiResult(
      requestKey: responseKey as String,
      translatedText: translatedText,
      sourceCharacters: sourceCharacters,
    );
  }

  @override
  Future<void> cancel({required String requestKey}) async {
    if (requestKey.trim().isEmpty || requestKey.length > 128) {
      throw ArgumentError.value(
        requestKey,
        'requestKey',
        'must be 1-128 characters',
      );
    }
    final encodedKey = Uri.encodeComponent(requestKey);
    final target = '/v1/translation/requests/$encodedKey/cancel';
    final auth = await _signer.authorize(method: 'POST', target: target);
    final response = await _transport.post(
      uri: _resolveTarget(target),
      headers: {'Authorization': 'DPoP ${auth.accessToken}'},
      body: {'proof': auth.proof},
    );
    if (response.statusCode != 200) {
      throw BackendTranslationApiError(
        'translation_cancellation_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _objectBody(response.body);
    if (body['request_key'] != requestKey || body['status'] is! String) {
      throw const BackendTranslationApiError('invalid_cancellation_response');
    }
  }

  Uri _resolveTarget(String target) => _baseUri.resolve(target.substring(1));

  static Map<String, Object?> _objectBody(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const BackendTranslationApiError('invalid_json_response');
    }
    return value;
  }

  static Uri _validatedBaseUri(Uri value) {
    final isLoopback =
        value.host == '127.0.0.1' ||
        value.host == 'localhost' ||
        value.host == '::1';
    if (!value.hasScheme ||
        !value.hasAuthority ||
        (value.scheme != 'https' && !(value.scheme == 'http' && isLoopback)) ||
        (value.path.isNotEmpty && value.path != '/') ||
        value.hasQuery ||
        value.hasFragment ||
        value.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        value,
        'baseUri',
        'must be an HTTPS origin or an HTTP loopback development origin',
      );
    }
    return value.replace(path: '/');
  }
}
