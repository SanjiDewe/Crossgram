// Dependency fields stay private while the constructor exposes public port
// names to keep the application boundary readable.
// ignore_for_file: prefer_initializing_formals

import '../../../core/network/json_http_transport.dart';
import '../../../core/security/authenticated_request_signer.dart';
import '../../chat/domain/chat_id.dart';
import '../application/voice_translation_ports.dart';

final class BackendVoiceTranslationApiError implements Exception {
  const BackendVoiceTranslationApiError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendVoiceTranslationApiError($code, $statusCode)';
}

final class BackendVoiceTranslationApi implements VoiceTranslationApiPort {
  BackendVoiceTranslationApi({
    required Uri baseUri,
    required BinaryHttpTransport transport,
    required AuthenticatedRequestSigner signer,
  }) : _baseUri = _validatedBaseUri(baseUri),
       _transport = transport,
       _signer = signer;

  final Uri _baseUri;
  final BinaryHttpTransport _transport;
  final AuthenticatedRequestSigner _signer;

  @override
  Future<VoiceTranslationResult> process({
    required String requestKey,
    required ChatId chatId,
    required CapturedVoiceAudio audio,
    required String targetLanguage,
  }) async {
    _validateRequestKey(requestKey);
    if (audio.bytes.isEmpty || audio.format.trim().isEmpty) {
      throw ArgumentError('voice audio must contain bytes and a format');
    }
    if (targetLanguage.trim().isEmpty) {
      throw ArgumentError.value(
        targetLanguage,
        'targetLanguage',
        'must not be blank',
      );
    }
    const target = '/v1/voice-translation/requests';
    final auth = await _signer.authorize(method: 'POST', target: target);
    final response = await _transport.postBytes(
      uri: _resolve(target),
      headers: {
        'Authorization': 'DPoP ${auth.accessToken}',
        'DPoP': auth.proof,
        'Content-Type': 'application/octet-stream',
        'X-Request-Key': requestKey,
        'X-Target-Language': targetLanguage,
      },
      body: audio.bytes,
    );
    if (response.statusCode != 200) {
      throw BackendVoiceTranslationApiError(
        'voice_translation_request_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _object(response.body);
    final responseKey = body['request_key'];
    final transcript = body['transcript'];
    final translatedText = body['translated_text'];
    final durationSeconds = body['processed_duration_seconds'];
    if (responseKey != requestKey ||
        transcript is! String ||
        transcript.trim().isEmpty ||
        translatedText is! String ||
        translatedText.trim().isEmpty ||
        durationSeconds is! int ||
        durationSeconds < 0) {
      throw const BackendVoiceTranslationApiError(
        'invalid_voice_translation_response',
      );
    }
    return VoiceTranslationResult(
      requestKey: responseKey as String,
      transcript: transcript,
      translatedText: translatedText,
      processedDurationMilliseconds: durationSeconds * 1000,
    );
  }

  @override
  Future<void> cancel({required String requestKey}) async {
    _validateRequestKey(requestKey);
    final target = '/v1/voice-translation/requests/$requestKey/cancel';
    final auth = await _signer.authorize(method: 'POST', target: target);
    final response = await _transport.postBytes(
      uri: _resolve(target),
      headers: {
        'Authorization': 'DPoP ${auth.accessToken}',
        'DPoP': auth.proof,
        'Content-Type': 'application/json',
      },
      body: const <int>[],
    );
    if (response.statusCode != 200) {
      throw BackendVoiceTranslationApiError(
        'voice_translation_cancellation_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _object(response.body);
    if (body['request_key'] != requestKey || body['status'] is! String) {
      throw const BackendVoiceTranslationApiError(
        'invalid_voice_cancellation_response',
      );
    }
  }

  Uri _resolve(String target) => _baseUri.resolve(target.substring(1));

  static void _validateRequestKey(String value) {
    if (value.trim().isEmpty || value.length > 112) {
      throw ArgumentError.value(
        value,
        'requestKey',
        'must be 1-112 characters',
      );
    }
  }

  static Map<String, Object?> _object(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const BackendVoiceTranslationApiError('invalid_json_response');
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
