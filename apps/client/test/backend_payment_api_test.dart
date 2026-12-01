import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/authenticated_request_signer.dart';
import 'package:sanovabase_client/src/features/payment/infrastructure/backend_payment_api.dart';

final class PaymentSigner implements AuthenticatedRequestSigner {
  ({String method, String target})? call;

  @override
  Future<AuthenticatedRequest> authorize({
    required String method,
    required String target,
  }) async {
    call = (method: method, target: target);
    return const AuthenticatedRequest(
      accessToken: 'access-token',
      proof: 'device-proof',
    );
  }
}

final class PaymentTransport implements JsonHttpGetTransport {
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

Map<String, Object?> invoiceJson({
  String status = 'complete',
  String? completionMode = 'chain',
  String? entitlementStatus = 'paid_waiting_capacity',
  int? waitingPosition = 1,
  String transferAmount = '10.100000000000000000',
}) => <String, Object?>{
  'id': '11111111-1111-4111-8111-111111111111',
  'plan_code': 'sanovabase_14d',
  'status': status,
  'completion_mode': completionMode,
  'network': 'ethereum-mainnet',
  'asset': 'USDC',
  'token_contract': '0xasset-contract',
  'recipient_address': '0xowner',
  'fiat_currency': 'USD',
  'fiat_amount': '10.00000000',
  'quoted_asset_per_fiat': '1.000000000000000000',
  'expected_received_amount': '10.000000000000000000',
  'network_fee_amount': '0.100000000000000000',
  'transfer_amount': transferAmount,
  'price_source': 'configured-price-source',
  'price_observed_at': '2026-11-30T00:00:00Z',
  'created_at': '2026-11-30T00:00:00Z',
  'expires_at': '2026-11-30T00:30:00Z',
  'completed_at': status == 'complete' ? '2026-11-30T00:05:00Z' : null,
  'entitlement_status': entitlementStatus,
  'waiting_position': waitingPosition,
  'transaction_hashes': <Object?>['0xtransaction'],
};

void main() {
  test(
    'fetches owned DPoP payment history and preserves exact amounts',
    () async {
      final transport = PaymentTransport()
        ..response = JsonHttpResponse(
          statusCode: 200,
          body: <String, Object?>{
            'server_time': '2026-11-30T00:10:00Z',
            'invoice_validity_seconds': 1800,
            'invoices': <Object?>[invoiceJson()],
          },
        );
      final signer = PaymentSigner();

      final result = await BackendPaymentApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        signer: signer,
      ).fetchHistory();

      expect(signer.call, (method: 'GET', target: '/v1/payments/invoices'));
      expect(
        transport.uri,
        Uri.parse('https://api.example.test/v1/payments/invoices'),
      );
      expect(transport.headers, {
        'Authorization': 'DPoP access-token',
        'DPoP': 'device-proof',
      });
      expect(result.invoiceValiditySeconds, 1800);
      expect(result.invoices.single.transferAmount, '10.100000000000000000');
      expect(result.invoices.single.entitlementStatus, 'paid_waiting_capacity');
      expect(result.invoices.single.waitingPosition, 1);
    },
  );

  test('accepts empty history without inventing invoices', () async {
    final transport = PaymentTransport()
      ..response = const JsonHttpResponse(
        statusCode: 200,
        body: <String, Object?>{
          'server_time': '2026-11-30T00:10:00Z',
          'invoice_validity_seconds': 1800,
          'invoices': <Object?>[],
        },
      );
    final history = await BackendPaymentApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: PaymentSigner(),
    ).fetchHistory();
    expect(history.invoices, isEmpty);
  });

  test('rejects inconsistent fee arithmetic and waiting position', () async {
    final invalidAmount = invoiceJson(transferAmount: '10.200000000000000000');
    final invalidWaiting = invoiceJson(waitingPosition: null);
    for (final invoice in [invalidAmount, invalidWaiting]) {
      final transport = PaymentTransport()
        ..response = JsonHttpResponse(
          statusCode: 200,
          body: <String, Object?>{
            'server_time': '2026-11-30T00:10:00Z',
            'invoice_validity_seconds': 1800,
            'invoices': <Object?>[invoice],
          },
        );
      await expectLater(
        BackendPaymentApi(
          baseUri: Uri.parse('https://api.example.test'),
          transport: transport,
          signer: PaymentSigner(),
        ).fetchHistory(),
        throwsA(
          isA<BackendPaymentApiError>().having(
            (error) => error.code,
            'code',
            'invalid_payment_history_response',
          ),
        ),
      );
    }
  });

  test('HTTP errors expose status but not provider response content', () async {
    final transport = PaymentTransport()
      ..response = const JsonHttpResponse(
        statusCode: 503,
        body: <String, Object?>{'detail': 'sensitive upstream body'},
      );
    await expectLater(
      BackendPaymentApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        signer: PaymentSigner(),
      ).fetchHistory(),
      throwsA(
        isA<BackendPaymentApiError>()
            .having((error) => error.statusCode, 'statusCode', 503)
            .having(
              (error) => error.toString(),
              'redacted error',
              isNot(contains('sensitive upstream body')),
            ),
      ),
    );
  });
}
