import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/authenticated_request_signer.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/infrastructure/backend_translation_api.dart';

final class FakeSigner implements AuthenticatedRequestSigner {
  final calls = <({String method, String target})>[];

  @override
  Future<AuthenticatedRequest> authorize({
    required String method,
    required String target,
  }) async {
    calls.add((method: method, target: target));
    return const AuthenticatedRequest(
      accessToken: 'local-access-token',
      proof: 'fresh-device-proof',
    );
  }
}

final class RecordedPost {
  const RecordedPost({
    required this.uri,
    required this.headers,
    required this.body,
  });

  final Uri uri;
  final Map<String, String> headers;
  final Map<String, Object?> body;
}

final class FakeJsonTransport implements JsonHttpTransport {
  JsonHttpResponse response = const JsonHttpResponse(
    statusCode: 200,
    body: <String, Object?>{},
  );
  final posts = <RecordedPost>[];

  @override
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    posts.add(RecordedPost(uri: uri, headers: headers, body: body));
    return response;
  }
}

BackendTranslationApi api({
  required FakeJsonTransport transport,
  required FakeSigner signer,
  Uri? baseUri,
}) {
  return BackendTranslationApi(
    baseUri: baseUri ?? Uri.parse('https://api.example.test'),
    transport: transport,
    signer: signer,
  );
}

void main() {
  test(
    'translation sends the exact backend contract with fresh DPoP proof',
    () async {
      final transport = FakeJsonTransport()
        ..response = const JsonHttpResponse(
          statusCode: 200,
          body: <String, Object?>{
            'request_key': 'request-1',
            'translated_text': 'Halo',
            'source_characters': 5,
          },
        );
      final signer = FakeSigner();

      final result = await api(transport: transport, signer: signer).translate(
        requestKey: 'request-1',
        chatId: const ChatId(9),
        sourceText: 'Hello',
        targetLanguage: 'Indonesian',
      );

      expect(signer.calls.single.method, 'POST');
      expect(signer.calls.single.target, '/v1/translation/requests');
      expect(
        transport.posts.single.uri,
        Uri.parse('https://api.example.test/v1/translation/requests'),
      );
      expect(transport.posts.single.headers, {
        'Authorization': 'DPoP local-access-token',
      });
      expect(transport.posts.single.body, {
        'request_key': 'request-1',
        'source_text': 'Hello',
        'target_language': 'Indonesian',
        'source_language': 'auto',
        'proof': 'fresh-device-proof',
      });
      expect(result.requestKey, 'request-1');
      expect(result.translatedText, 'Halo');
      expect(result.sourceCharacters, 5);
    },
  );

  test(
    'cancellation signs the exact encoded target and sends no content',
    () async {
      final transport = FakeJsonTransport()
        ..response = const JsonHttpResponse(
          statusCode: 200,
          body: <String, Object?>{
            'request_key': 'request / 2',
            'status': 'cancel_requested',
          },
        );
      final signer = FakeSigner();

      await api(
        transport: transport,
        signer: signer,
      ).cancel(requestKey: 'request / 2');

      const target = '/v1/translation/requests/request%20%2F%202/cancel';
      expect(signer.calls.single.target, target);
      expect(transport.posts.single.uri.path, target);
      expect(transport.posts.single.body, {'proof': 'fresh-device-proof'});
      expect(transport.posts.single.body.containsKey('source_text'), isFalse);
    },
  );

  test('rejects non-loopback cleartext backend origins', () {
    expect(
      () => api(
        transport: FakeJsonTransport(),
        signer: FakeSigner(),
        baseUri: Uri.parse('http://api.example.test'),
      ),
      throwsArgumentError,
    );
    expect(
      () => api(
        transport: FakeJsonTransport(),
        signer: FakeSigner(),
        baseUri: Uri.parse('http://127.0.0.1:8000'),
      ),
      returnsNormally,
    );
  });

  test(
    'fails closed on mismatched request identity or empty translation',
    () async {
      final transport = FakeJsonTransport()
        ..response = const JsonHttpResponse(
          statusCode: 200,
          body: <String, Object?>{
            'request_key': 'different-request',
            'translated_text': '',
            'source_characters': 5,
          },
        );

      await expectLater(
        api(transport: transport, signer: FakeSigner()).translate(
          requestKey: 'request-1',
          chatId: const ChatId(1),
          sourceText: 'Hello',
          targetLanguage: 'Indonesian',
        ),
        throwsA(
          isA<BackendTranslationApiError>().having(
            (error) => error.code,
            'code',
            'invalid_translation_response',
          ),
        ),
      );
    },
  );

  test(
    'HTTP errors expose status metadata but never echo response content',
    () async {
      final transport = FakeJsonTransport()
        ..response = const JsonHttpResponse(
          statusCode: 502,
          body: <String, Object?>{'detail': 'sensitive provider response'},
        );

      await expectLater(
        api(transport: transport, signer: FakeSigner()).translate(
          requestKey: 'request-1',
          chatId: const ChatId(1),
          sourceText: 'private source text',
          targetLanguage: 'Indonesian',
        ),
        throwsA(
          isA<BackendTranslationApiError>()
              .having((error) => error.statusCode, 'statusCode', 502)
              .having(
                (error) => error.toString(),
                'safe error',
                isNot(contains('sensitive provider response')),
              )
              .having(
                (error) => error.toString(),
                'no source content',
                isNot(contains('private source text')),
              ),
        ),
      );
    },
  );
}
