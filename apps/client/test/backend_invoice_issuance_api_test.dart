import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/authenticated_request_signer.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_invoice_issuance_api.dart';

final class IssuanceSigner implements AuthenticatedRequestSigner {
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

final class IssuanceTransport implements JsonHttpTransport {
  JsonHttpResponse response = const JsonHttpResponse(
    statusCode: 500,
    body: null,
  );
  Uri? uri;
  Map<String, String>? headers;
  Map<String, Object?>? body;

  @override
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    this.uri = uri;
    this.headers = headers;
    this.body = body;
    return response;
  }
}

Map<String, Object?> issuedInvoiceJson() => <String, Object?>{
  'id': '11111111-1111-4111-8111-111111111111',
  'plan_code': 'sanovabase_7d',
  'status': 'pending',
  'completion_mode': null,
  'network': 'ethereum-mainnet',
  'asset': 'USDC',
  'token_contract': '0xasset-contract',
  'recipient_address': '0xowner',
  'fiat_currency': 'USD',
  'fiat_amount': '10.00000000',
  'quoted_asset_per_fiat': '1.000000000000000000',
  'expected_received_amount': '10.000000000000000000',
  'network_fee_amount': '0.100000000000000000',
  'transfer_amount': '10.100000000000000000',
  'price_source': 'configured-source',
  'price_observed_at': '2026-12-01T00:00:00Z',
  'created_at': '2026-12-01T00:00:00Z',
  'expires_at': '2026-12-01T00:30:00Z',
  'completed_at': null,
  'entitlement_status': null,
  'waiting_position': null,
  'transaction_hashes': <Object?>[],
};

void main() {
  test('issues only the selected identifiers with fresh DPoP proof', () async {
    final transport = IssuanceTransport()
      ..response = JsonHttpResponse(statusCode: 201, body: issuedInvoiceJson());
    final signer = IssuanceSigner();
    final api = BackendInvoiceIssuanceApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: signer,
    );

    final invoice = await api.issue(
      requestKey: 'invoice-request-1',
      planCode: 'sanovabase_7d',
      network: 'ethereum-mainnet',
      asset: 'USDC',
    );

    expect(signer.call, (method: 'POST', target: '/v1/payments/invoices'));
    expect(
      transport.uri,
      Uri.parse('https://api.example.test/v1/payments/invoices'),
    );
    expect(transport.headers, {'Authorization': 'DPoP access-token'});
    expect(transport.body, {
      'request_key': 'invoice-request-1',
      'plan_code': 'sanovabase_7d',
      'network': 'ethereum-mainnet',
      'asset': 'USDC',
      'proof': 'request-proof',
    });
    expect(invoice.status, 'pending');
    expect(invoice.transferAmount, '10.100000000000000000');
  });

  test(
    'conflict and provider failures expose only safe status metadata',
    () async {
      for (final statusCode in [409, 503]) {
        final transport = IssuanceTransport()
          ..response = JsonHttpResponse(
            statusCode: statusCode,
            body: const <String, Object?>{'detail': 'sensitive provider body'},
          );
        await expectLater(
          BackendInvoiceIssuanceApi(
            baseUri: Uri.parse('https://api.example.test'),
            transport: transport,
            signer: IssuanceSigner(),
          ).issue(
            requestKey: 'invoice-request-2',
            planCode: 'sanovabase_7d',
            network: 'ethereum-mainnet',
            asset: 'USDC',
          ),
          throwsA(
            isA<BackendInvoiceIssuanceError>()
                .having((error) => error.statusCode, 'statusCode', statusCode)
                .having(
                  (error) => error.toString(),
                  'redacted error',
                  isNot(contains('sensitive provider body')),
                ),
          ),
        );
      }
    },
  );

  test('blank identifiers are rejected before signing or transport', () async {
    final signer = IssuanceSigner();
    final transport = IssuanceTransport();
    await expectLater(
      BackendInvoiceIssuanceApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        signer: signer,
      ).issue(
        requestKey: ' ',
        planCode: 'sanovabase_7d',
        network: 'ethereum-mainnet',
        asset: 'USDC',
      ),
      throwsArgumentError,
    );
    expect(signer.call, isNull);
    expect(transport.uri, isNull);
  });
}
