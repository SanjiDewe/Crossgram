import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/backend_auth_api.dart';
import 'package:sanovabase_client/src/core/security/device_enrollment.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';

final class AuthMemoryStorage implements SecureStoragePort {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

final class AuthRecordedPost {
  const AuthRecordedPost({required this.uri, required this.body});

  final Uri uri;
  final Map<String, Object?> body;
}

final class QueuedAuthTransport implements JsonHttpTransport {
  final responses = <JsonHttpResponse>[];
  final posts = <AuthRecordedPost>[];

  @override
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    posts.add(AuthRecordedPost(uri: uri, body: body));
    return responses.removeAt(0);
  }
}

void main() {
  test('starts Telegram login with the exact PKCE backend contract', () async {
    final transport = QueuedAuthTransport()
      ..responses.add(
        const JsonHttpResponse(
          statusCode: 200,
          body: <String, Object?>{
            'authorization_url': 'https://oauth.telegram.org/auth?state=opaque',
            'state': 'server-state',
            'expires_at': '2026-11-30T01:05:00Z',
          },
        ),
      );
    final subject = BackendAuthApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      secrets: SecureSecretStore(AuthMemoryStorage()),
    );
    const challenge = '6oZqdX5MOLq_qBJ8vppAnT4fk6AP8UiP9zX8-Rev_9A';

    final attempt = await subject.startTelegramLogin(
      redirectUri: 'sanovabase://auth/callback',
      codeChallenge: challenge,
    );

    expect(transport.posts.single.uri.path, '/v1/auth/telegram/attempts');
    expect(transport.posts.single.body, {
      'redirect_uri': 'sanovabase://auth/callback',
      'code_challenge': challenge,
    });
    expect(attempt.state, 'server-state');
    expect(attempt.authorizationUrl.scheme, 'https');
  });

  test(
    'exchanges code, proves device possession, and stores tokens atomically',
    () async {
      final codeVerifier = List.filled(43, 'v').join();
      final nonce = List<int>.generate(32, (index) => index);
      final encodedNonce = base64Url.encode(nonce).replaceAll('=', '');
      final transport = QueuedAuthTransport()
        ..responses.addAll([
          JsonHttpResponse(
            statusCode: 200,
            body: <String, Object?>{
              'challenge_id': '123e4567-e89b-42d3-a456-426614174000',
              'nonce': encodedNonce,
              'expires_at': '2026-11-29T17:05:00Z',
              'telegram_user_id': 1234567,
            },
          ),
          const JsonHttpResponse(
            statusCode: 200,
            body: <String, Object?>{
              'access_token': 'access-token',
              'access_expires_at': '2026-11-29T17:10:00Z',
              'refresh_token': 'refresh-token-value-long-enough',
              'refresh_expires_at': '2026-12-29T17:00:00Z',
              'token_type': 'DPoP',
            },
          ),
        ]);
      final storage = AuthMemoryStorage();
      final enrollment = await DeviceEnrollmentFactory().create();
      final subject = BackendAuthApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: transport,
        secrets: SecureSecretStore(storage),
      );

      final challenge = await subject.exchangeTelegramCode(
        state: 'login-state',
        code: 'authorization-code',
        codeVerifier: codeVerifier,
        redirectUri: 'sanovabase://auth/callback',
        enrollment: enrollment,
      );
      final tokens = await subject.completeDeviceEnrollment(
        enrollment: enrollment,
        challenge: challenge,
      );

      expect(transport.posts[0].uri.path, '/v1/auth/telegram/exchange');
      expect(transport.posts[0].body, {
        'state': 'login-state',
        'code': 'authorization-code',
        'code_verifier': codeVerifier,
        'redirect_uri': 'sanovabase://auth/callback',
        'device_public_key': enrollment.encodedPublicKey,
      });
      expect(transport.posts[1].uri.path, '/v1/auth/device/complete');
      expect(transport.posts[1].body['challenge_id'], challenge.challengeId);
      expect(transport.posts[1].body['nonce'], encodedNonce);
      expect(tokens.accessToken, 'access-token');
      expect(
        base64Url.decode(
          base64Url.normalize(
            storage.values[SecureSecret.devicePrivateKey.storageKey]!,
          ),
        ),
        hasLength(32),
      );
      expect(
        storage.values[SecureSecret.internalAccessToken.storageKey],
        'access-token',
      );
      expect(
        storage.values[SecureSecret.internalRefreshToken.storageKey],
        'refresh-token-value-long-enough',
      );

      final publicKey = SimplePublicKey(
        base64Url.decode(base64Url.normalize(enrollment.encodedPublicKey)),
        type: KeyPairType.ed25519,
      );
      final signature = base64Url.decode(
        base64Url.normalize(transport.posts[1].body['signature']! as String),
      );
      final challengePayload = <int>[
        ...utf8.encode('sanovabase-device-proof-v1\u0000'),
        ...const [
          0x12,
          0x3e,
          0x45,
          0x67,
          0xe8,
          0x9b,
          0x42,
          0xd3,
          0xa4,
          0x56,
          0x42,
          0x66,
          0x14,
          0x17,
          0x40,
          0x00,
        ],
        ...nonce,
      ];
      expect(
        await Ed25519().verify(
          challengePayload,
          signature: Signature(signature, publicKey: publicKey),
        ),
        isTrue,
      );
    },
  );

  test(
    'backend rejection or malformed token response stores no credential',
    () async {
      final codeVerifier = List.filled(43, 'v').join();
      final nonce = base64Url
          .encode(List<int>.filled(32, 7))
          .replaceAll('=', '');
      final enrollment = await DeviceEnrollmentFactory().create();
      final rejectedTransport = QueuedAuthTransport()
        ..responses.add(
          const JsonHttpResponse(statusCode: 401, body: <String, Object?>{}),
        );
      final rejectedStorage = AuthMemoryStorage();
      final rejectedApi = BackendAuthApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: rejectedTransport,
        secrets: SecureSecretStore(rejectedStorage),
      );

      await expectLater(
        rejectedApi.exchangeTelegramCode(
          state: 'state',
          code: 'code',
          codeVerifier: codeVerifier,
          redirectUri: 'sanovabase://auth/callback',
          enrollment: enrollment,
        ),
        throwsA(isA<BackendAuthApiError>()),
      );
      expect(rejectedStorage.values, isEmpty);

      final malformedTransport = QueuedAuthTransport()
        ..responses.add(
          const JsonHttpResponse(
            statusCode: 200,
            body: <String, Object?>{'token_type': 'Bearer'},
          ),
        );
      final malformedStorage = AuthMemoryStorage();
      final malformedApi = BackendAuthApi(
        baseUri: Uri.parse('https://api.example.test'),
        transport: malformedTransport,
        secrets: SecureSecretStore(malformedStorage),
      );
      final challenge = DeviceChallengeContract(
        challengeId: '123e4567-e89b-42d3-a456-426614174000',
        nonce: nonce,
        expiresAt: DateTime.utc(2026, 11, 29, 17, 5),
        telegramUserId: 1234567,
      );

      await expectLater(
        malformedApi.completeDeviceEnrollment(
          enrollment: enrollment,
          challenge: challenge,
        ),
        throwsA(
          isA<BackendAuthApiError>().having(
            (error) => error.code,
            'code',
            'invalid_token_response',
          ),
        ),
      );
      expect(malformedStorage.values, isEmpty);
    },
  );
}
