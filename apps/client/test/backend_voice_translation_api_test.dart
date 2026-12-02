import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/authenticated_request_signer.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/voice_translation/application/voice_translation_ports.dart';
import 'package:sanovabase_client/src/features/voice_translation/infrastructure/backend_voice_translation_api.dart';

final class _Signer implements AuthenticatedRequestSigner {
  final calls = <({String method, String target})>[];

  @override
  Future<AuthenticatedRequest> authorize({
    required String method,
    required String target,
  }) async {
    calls.add((method: method, target: target));
    return const AuthenticatedRequest(accessToken: 'token', proof: 'proof');
  }
}

final class _BinaryTransport implements BinaryHttpTransport {
  Uri? uri;
  Map<String, String>? headers;
  List<int>? body;
  JsonHttpResponse response = const JsonHttpResponse(
    statusCode: 200,
    body: {
      'request_key': 'voice-1',
      'transcript': 'hello',
      'translated_text': 'halo',
      'processed_duration_seconds': 7,
    },
  );

  @override
  Future<JsonHttpResponse> postBytes({
    required Uri uri,
    required Map<String, String> headers,
    required List<int> body,
  }) async {
    this.uri = uri;
    this.headers = headers;
    this.body = body;
    return response;
  }
}

void main() {
  test('matches backend binary voice contract and maps duration', () async {
    final signer = _Signer();
    final transport = _BinaryTransport();
    final api = BackendVoiceTranslationApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: signer,
    );

    final result = await api.process(
      requestKey: 'voice-1',
      chatId: const ChatId(9),
      audio: CapturedVoiceAudio(
        bytes: const [1, 2, 3],
        format: 'wav',
        durationMilliseconds: 1000,
      ),
      targetLanguage: 'Indonesian',
    );

    expect(result.requestKey, 'voice-1');
    expect(result.transcript, 'hello');
    expect(result.translatedText, 'halo');
    expect(result.processedDurationMilliseconds, 7000);
    expect(
      transport.uri,
      Uri.parse('https://api.example.test/v1/voice-translation/requests'),
    );
    expect(transport.body, [1, 2, 3]);
    expect(transport.headers, containsPair('X-Request-Key', 'voice-1'));
    expect(transport.headers, containsPair('X-Target-Language', 'Indonesian'));
    expect(transport.headers, containsPair('DPoP', 'proof'));
  });

  test('rejects mismatched response key before exposing a result', () async {
    final transport = _BinaryTransport()
      ..response = const JsonHttpResponse(
        statusCode: 200,
        body: {
          'request_key': 'other-key',
          'transcript': 'hello',
          'translated_text': 'halo',
          'processed_duration_seconds': 1,
        },
      );
    final api = BackendVoiceTranslationApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: _Signer(),
    );

    await expectLater(
      api.process(
        requestKey: 'voice-1',
        chatId: const ChatId(9),
        audio: CapturedVoiceAudio(
          bytes: const [1],
          format: 'wav',
          durationMilliseconds: 1,
        ),
        targetLanguage: 'Indonesian',
      ),
      throwsA(isA<BackendVoiceTranslationApiError>()),
    );
  });
}
