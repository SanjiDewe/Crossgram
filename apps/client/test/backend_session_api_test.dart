import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/backend_session_api.dart';
import 'package:sanovabase_client/src/core/security/device_request_signer.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';

const _accessToken =
    'e30.eyJzaWQiOiIxMjNlNDU2Ny1lODliLTQyZDMtYTQ1Ni00MjY2MTQxNzQwMDAifQ.signature';
const _deviceKey =
    'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8'; // gitleaks:allow

final class SessionMemoryStorage implements SecureStoragePort {
  final values = <String, String>{};
  final undeletable = <String>{};

  @override
  Future<void> delete(String key) async {
    if (!undeletable.contains(key)) {
      values.remove(key);
    }
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

final class SessionPost {
  const SessionPost({
    required this.uri,
    required this.headers,
    required this.body,
  });

  final Uri uri;
  final Map<String, String> headers;
  final Map<String, Object?> body;
}

final class SessionTransport implements JsonHttpTransport {
  final responses = <JsonHttpResponse>[];
  final posts = <SessionPost>[];

  @override
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    posts.add(SessionPost(uri: uri, headers: headers, body: body));
    return responses.removeAt(0);
  }
}

({BackendSessionApi api, SessionMemoryStorage storage}) subject(
  SessionTransport transport,
) {
  final storage = SessionMemoryStorage()
    ..values[SecureSecret.devicePrivateKey.storageKey] = _deviceKey
    ..values[SecureSecret.internalAccessToken.storageKey] = _accessToken
    ..values[SecureSecret.internalRefreshToken.storageKey] = 'old-refresh'
    ..values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey] = 'tdlib-key';
  final secrets = SecureSecretStore(storage);
  final signer = DeviceRequestSigner(
    secrets: secrets,
    clock: () =>
        DateTime.fromMillisecondsSinceEpoch(1795948800 * 1000, isUtc: true),
    jtiFactory: () => 'session-jti',
  );
  return (
    api: BackendSessionApi(
      baseUri: Uri.parse('https://api.example.test'),
      transport: transport,
      requestSigner: signer,
      refreshSigner: signer,
      secrets: secrets,
    ),
    storage: storage,
  );
}

void main() {
  test(
    'refresh sends bound proof and atomically rotates both tokens',
    () async {
      final transport = SessionTransport()
        ..responses.add(
          const JsonHttpResponse(
            statusCode: 200,
            body: <String, Object?>{
              'access_token': 'new-access',
              'access_expires_at': '2026-11-30T01:10:00Z',
              'refresh_token': 'new-refresh',
              'refresh_expires_at': '2026-12-30T01:00:00Z',
              'token_type': 'DPoP',
            },
          ),
        );
      final (:api, :storage) = subject(transport);

      final tokens = await api.refresh();

      expect(transport.posts.single.uri.path, '/v1/auth/refresh');
      expect(transport.posts.single.headers, isEmpty);
      expect(transport.posts.single.body['refresh_token'], 'old-refresh');
      expect(transport.posts.single.body['proof'], isA<String>());
      expect(tokens.accessToken, 'new-access');
      expect(
        storage.values[SecureSecret.internalAccessToken.storageKey],
        'new-access',
      );
      expect(
        storage.values[SecureSecret.internalRefreshToken.storageKey],
        'new-refresh',
      );
      expect(
        storage.values[SecureSecret.devicePrivateKey.storageKey],
        _deviceKey,
      );
    },
  );

  test(
    'refresh 401 clears invalid tokens but preserves local device data',
    () async {
      final transport = SessionTransport()
        ..responses.add(
          const JsonHttpResponse(statusCode: 401, body: <String, Object?>{}),
        );
      final (:api, :storage) = subject(transport);

      await expectLater(
        api.refresh(),
        throwsA(
          isA<BackendSessionApiError>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(
        storage.values[SecureSecret.internalAccessToken.storageKey],
        isNull,
      );
      expect(
        storage.values[SecureSecret.internalRefreshToken.storageKey],
        isNull,
      );
      expect(
        storage.values[SecureSecret.devicePrivateKey.storageKey],
        _deviceKey,
      );
      expect(
        storage.values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey],
        'tdlib-key',
      );
    },
  );

  test(
    'refresh transient failure preserves the current credential pair',
    () async {
      final transport = SessionTransport()
        ..responses.add(
          const JsonHttpResponse(statusCode: 503, body: <String, Object?>{}),
        );
      final (:api, :storage) = subject(transport);

      await expectLater(api.refresh(), throwsA(isA<BackendSessionApiError>()));

      expect(
        storage.values[SecureSecret.internalAccessToken.storageKey],
        _accessToken,
      );
      expect(
        storage.values[SecureSecret.internalRefreshToken.storageKey],
        'old-refresh',
      );
    },
  );

  test('logout revokes backend then clears only app-session tokens', () async {
    final transport = SessionTransport()
      ..responses.add(const JsonHttpResponse(statusCode: 204, body: null));
    final (:api, :storage) = subject(transport);

    await api.logout();

    expect(transport.posts.single.uri.path, '/v1/auth/logout');
    expect(
      transport.posts.single.headers['Authorization'],
      'DPoP $_accessToken',
    );
    expect(transport.posts.single.body['proof'], isA<String>());
    expect(storage.values[SecureSecret.internalAccessToken.storageKey], isNull);
    expect(
      storage.values[SecureSecret.internalRefreshToken.storageKey],
      isNull,
    );
    expect(
      storage.values[SecureSecret.devicePrivateKey.storageKey],
      _deviceKey,
    );
    expect(
      storage.values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey],
      'tdlib-key',
    );
  });

  test(
    'logout server failure does not falsely clear or report success',
    () async {
      final transport = SessionTransport()
        ..responses.add(
          const JsonHttpResponse(statusCode: 503, body: <String, Object?>{}),
        );
      final (:api, :storage) = subject(transport);

      await expectLater(api.logout(), throwsA(isA<BackendSessionApiError>()));

      expect(
        storage.values[SecureSecret.internalAccessToken.storageKey],
        _accessToken,
      );
      expect(
        storage.values[SecureSecret.internalRefreshToken.storageKey],
        'old-refresh',
      );
    },
  );

  test('logout reports local cleanup failure', () async {
    final transport = SessionTransport()
      ..responses.add(const JsonHttpResponse(statusCode: 204, body: null));
    final (:api, :storage) = subject(transport);
    storage.undeletable.add(SecureSecret.internalRefreshToken.storageKey);

    await expectLater(
      api.logout(),
      throwsA(
        isA<BackendSessionApiError>().having(
          (error) => error.code,
          'code',
          'local_session_cleanup_failed',
        ),
      ),
    );
  });

  test('unlink revokes backend without deleting local state', () async {
    final transport = SessionTransport()
      ..responses.add(const JsonHttpResponse(statusCode: 204, body: null));
    final (:api, :storage) = subject(transport);

    await api.revokeForUnlink();

    expect(transport.posts.single.uri.path, '/v1/auth/unlink');
    expect(
      transport.posts.single.headers['Authorization'],
      'DPoP $_accessToken',
    );
    expect(transport.posts.single.body['proof'], isA<String>());
    expect(
      storage.values[SecureSecret.internalAccessToken.storageKey],
      _accessToken,
    );
    expect(
      storage.values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey],
      'tdlib-key',
    );
  });

  test(
    'unlink treats an already revoked backend session as idempotent',
    () async {
      final transport = SessionTransport()
        ..responses.add(
          const JsonHttpResponse(statusCode: 401, body: <String, Object?>{}),
        );
      final (:api, :storage) = subject(transport);

      await api.revokeForUnlink();

      expect(storage.values, isNotEmpty);
    },
  );
}
