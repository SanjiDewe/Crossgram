import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/authenticated_request_signer.dart';
import 'package:sanovabase_client/src/features/subscription/infrastructure/backend_subscription_api.dart';

final class SubscriptionSigner implements AuthenticatedRequestSigner {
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

final class SubscriptionTransport implements JsonHttpGetTransport {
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

Map<String, Object?> subscriptionJson({
  required String status,
  int? queuePosition,
}) => <String, Object?>{
  'plan_code': 'sanovabase_7d',
  'status': status,
  'starts_at': '2026-11-30T00:00:00Z',
  'ends_at': '2026-12-07T00:00:00Z',
  'queue_position': queuePosition,
  'quotas': <Object?>[
    <String, Object?>{
      'kind': 'text_characters',
      'limit_units': 80000,
      'consumed_units': 1200,
      'reserved_units': 300,
      'remaining_units': 78500,
    },
  ],
};

void main() {
  test('fetches DPoP-bound active quota and ordered queue metadata', () async {
    final transport = SubscriptionTransport()
      ..response = JsonHttpResponse(
        statusCode: 200,
        body: <String, Object?>{
          'active': subscriptionJson(status: 'active'),
          'queued': <Object?>[
            subscriptionJson(status: 'queued', queuePosition: 1),
          ],
          'paid_waiting_capacity': <Object?>[
            <String, Object?>{
              'plan_code': 'sanovabase_30d',
              'paid_at': '2026-11-30T01:00:00Z',
              'waiting_position': 1,
            },
          ],
          'trial': <String, Object?>{
            'status': 'active',
            'starts_at': '2026-12-01T00:00:00Z',
            'ends_at': '2026-12-08T00:00:00Z',
            'quotas': <Object?>[
              <String, Object?>{
                'kind': 'text_characters',
                'limit_units': 40000,
                'consumed_units': 1200,
                'reserved_units': 300,
                'remaining_units': 38500,
              },
              <String, Object?>{
                'kind': 'stt_seconds',
                'limit_units': 1800,
                'consumed_units': 60,
                'reserved_units': 0,
                'remaining_units': 1740,
              },
            ],
            'daily_requests': <Object?>[
              <String, Object?>{
                'kind': 'text',
                'limit_requests': 15,
                'used_requests': 3,
                'remaining_requests': 12,
              },
              <String, Object?>{
                'kind': 'voice',
                'limit_requests': 5,
                'used_requests': 1,
                'remaining_requests': 4,
              },
            ],
          },
          'queue_capacity': 3,
        },
      );
    final signer = SubscriptionSigner();
    final api = BackendSubscriptionApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: signer,
    );

    final result = await api.fetchOverview();

    expect(signer.call, (method: 'GET', target: '/v1/subscription'));
    expect(
      transport.uri,
      Uri.parse('https://api.example.test/v1/subscription'),
    );
    expect(transport.headers, {
      'Authorization': 'DPoP access-token',
      'DPoP': 'device-proof',
    });
    expect(result.active!.quotas.single.remainingUnits, 78500);
    expect(result.queued.single.queuePosition, 1);
    expect(result.paidWaitingCapacity.single.planCode, 'sanovabase_30d');
    expect(result.paidWaitingCapacity.single.waitingPosition, 1);
    expect(result.trial!.status, 'active');
    expect(result.trial!.quotas.first.remainingUnits, 38500);
    expect(result.trial!.dailyRequests.last.remainingRequests, 4);
    expect(result.queueCapacity, 3);
  });

  test('accepts an account with no active subscription', () async {
    final transport = SubscriptionTransport()
      ..response = const JsonHttpResponse(
        statusCode: 200,
        body: <String, Object?>{
          'active': null,
          'queued': <Object?>[],
          'paid_waiting_capacity': <Object?>[],
          'trial': <String, Object?>{
            'status': 'eligible',
            'starts_at': null,
            'ends_at': null,
            'quotas': <Object?>[],
            'daily_requests': <Object?>[],
          },
          'queue_capacity': 3,
        },
      );
    final result = await BackendSubscriptionApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      signer: SubscriptionSigner(),
    ).fetchOverview();
    expect(result.active, isNull);
    expect(result.queued, isEmpty);
    expect(result.paidWaitingCapacity, isEmpty);
    expect(result.trial!.status, 'eligible');
  });

  test('rejects inconsistent quota arithmetic and unordered queue', () async {
    final invalid = subscriptionJson(status: 'queued', queuePosition: 2);
    final transport = SubscriptionTransport()
      ..response = JsonHttpResponse(
        statusCode: 200,
        body: <String, Object?>{
          'active': null,
          'queued': <Object?>[invalid],
          'paid_waiting_capacity': <Object?>[],
          'queue_capacity': 3,
        },
      );
    await expectLater(
      BackendSubscriptionApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        signer: SubscriptionSigner(),
      ).fetchOverview(),
      throwsA(
        isA<BackendSubscriptionApiError>().having(
          (error) => error.code,
          'code',
          'invalid_subscription_response',
        ),
      ),
    );
  });

  test('HTTP errors expose only safe status metadata', () async {
    final transport = SubscriptionTransport()
      ..response = const JsonHttpResponse(
        statusCode: 502,
        body: <String, Object?>{'detail': 'sensitive provider output'},
      );
    await expectLater(
      BackendSubscriptionApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        signer: SubscriptionSigner(),
      ).fetchOverview(),
      throwsA(
        isA<BackendSubscriptionApiError>()
            .having((error) => error.statusCode, 'statusCode', 502)
            .having(
              (error) => error.toString(),
              'redacted error',
              isNot(contains('sensitive provider output')),
            ),
      ),
    );
  });
}
