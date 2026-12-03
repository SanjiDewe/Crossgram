import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/authenticated_request_signer.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_options_api.dart';

final class _Signer implements AuthenticatedRequestSigner {
  ({String method, String target})? call;

  @override
  Future<AuthenticatedRequest> authorize({
    required String method,
    required String target,
  }) async {
    call = (method: method, target: target);
    return const AuthenticatedRequest(
      accessToken: 'access-token',
      proof: 'request-proof',
    );
  }
}

final class _Transport implements JsonHttpGetTransport {
  JsonHttpResponse response = const JsonHttpResponse(
    statusCode: 500,
    body: null,
  );
  Uri? uri;
  Map<String, String>? headers;

  @override
  Future<JsonHttpResponse> get({
    required Uri uri,
    required Map<String, String> headers,
  }) async {
    this.uri = uri;
    this.headers = headers;
    return response;
  }
}

void main() {
  test('loads only backend-verified plans and active payment routes', () async {
    final signer = _Signer();
    final transport = _Transport()
      ..response = const JsonHttpResponse(
        statusCode: 200,
        body: <String, Object?>{
          'plans': <Object?>[
            <String, Object?>{
              'code': 'sanovabase_7d',
              'duration_seconds': 604800,
              'text_character_quota': 80000,
              'stt_seconds_quota': 3600,
            },
          ],
          'routes': <Object?>[
            <String, Object?>{
              'network': 'ethereum-mainnet',
              'asset': 'USDC',
              'token_contract': 'test-contract',
            },
          ],
        },
      );
    final api = BackendPaymentOptionsApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: signer,
    );

    final options = await api.fetch();

    expect(signer.call, (method: 'GET', target: '/v1/payments/options'));
    expect(
      transport.uri,
      Uri.parse('https://api.example.test/v1/payments/options'),
    );
    expect(transport.headers, {
      'Authorization': 'DPoP access-token',
      'DPoP': 'request-proof',
    });
    expect(options.plans.single.code, 'sanovabase_7d');
    expect(options.routes.single.network, 'ethereum-mainnet');
  });

  test('rejects duplicate routes and provider response content', () async {
    final route = <String, Object?>{
      'network': 'ethereum-mainnet',
      'asset': 'USDC',
      'token_contract': null,
    };
    final transport = _Transport()
      ..response = JsonHttpResponse(
        statusCode: 200,
        body: <String, Object?>{
          'plans': const <Object?>[
            <String, Object?>{
              'code': 'sanovabase_7d',
              'duration_seconds': 604800,
              'text_character_quota': 80000,
              'stt_seconds_quota': 3600,
            },
          ],
          'routes': <Object?>[route, route],
        },
      );

    await expectLater(
      BackendPaymentOptionsApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        signer: _Signer(),
      ).fetch(),
      throwsA(
        isA<BackendPaymentOptionsError>().having(
          (error) => error.code,
          'code',
          'invalid_payment_options_response',
        ),
      ),
    );
  });
}
