import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';

final class MemorySecureStorage implements SecureStoragePort {
  final values = <String, String>{};
  final undeletable = <String>{};
  final unwritable = <String>{};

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
    if (unwritable.contains(key)) {
      throw StateError('simulated secure-storage write failure');
    }
    values[key] = value;
  }
}

void main() {
  test(
    'ordinary logout deletes tokens but preserves local Telegram keys',
    () async {
      final backend = MemorySecureStorage();
      final store = SecureSecretStore(backend);
      for (final secret in SecureSecret.values) {
        await store.write(secret, 'secret-${secret.name}');
      }

      final result = await store.clearAppSession();

      expect(result.isComplete, isTrue);
      expect(await store.read(SecureSecret.internalAccessToken), isNull);
      expect(await store.read(SecureSecret.internalRefreshToken), isNull);
      expect(await store.read(SecureSecret.devicePrivateKey), isNotNull);
      expect(
        await store.read(SecureSecret.tdlibDatabaseEncryptionKey),
        isNotNull,
      );
    },
  );

  test('unlink deletes and verifies every account secret', () async {
    final backend = MemorySecureStorage();
    final store = SecureSecretStore(backend);
    for (final secret in SecureSecret.values) {
      await store.write(secret, 'secret-${secret.name}');
    }

    final result = await store.clearForUnlink();

    expect(result.isComplete, isTrue);
    expect(result.deleted, SecureSecret.values.toSet());
    expect(backend.values, isEmpty);
  });

  test('unlink reports a secret that could not be deleted', () async {
    final backend = MemorySecureStorage();
    final store = SecureSecretStore(backend);
    await store.write(SecureSecret.devicePrivateKey, 'device-secret');
    backend.undeletable.add(SecureSecret.devicePrivateKey.storageKey);

    final result = await store.clearForUnlink();

    expect(result.isComplete, isFalse);
    expect(result.remaining, {SecureSecret.devicePrivateKey});
  });

  test('empty secret values are rejected', () async {
    final store = SecureSecretStore(MemorySecureStorage());

    await expectLater(
      store.write(SecureSecret.internalAccessToken, ''),
      throwsArgumentError,
    );
  });

  test('device session write verifies all credentials', () async {
    final backend = MemorySecureStorage();
    final store = SecureSecretStore(backend);

    await store.replaceDeviceSession(
      devicePrivateKey: 'device-key',
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    );

    expect(await store.read(SecureSecret.devicePrivateKey), 'device-key');
    expect(await store.read(SecureSecret.internalAccessToken), 'access-token');
    expect(
      await store.read(SecureSecret.internalRefreshToken),
      'refresh-token',
    );
  });

  test('partial session write is removed but TDLib key is preserved', () async {
    final backend = MemorySecureStorage()
      ..values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey] = 'tdlib-key'
      ..unwritable.add(SecureSecret.internalRefreshToken.storageKey);
    final store = SecureSecretStore(backend);

    await expectLater(
      store.replaceDeviceSession(
        devicePrivateKey: 'device-key',
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
      ),
      throwsA(isA<SecureSessionWriteError>()),
    );

    expect(await store.read(SecureSecret.devicePrivateKey), isNull);
    expect(await store.read(SecureSecret.internalAccessToken), isNull);
    expect(await store.read(SecureSecret.internalRefreshToken), isNull);
    expect(
      await store.read(SecureSecret.tdlibDatabaseEncryptionKey),
      'tdlib-key',
    );
  });

  test(
    'failed token rotation removes tokens but preserves device key',
    () async {
      final backend = MemorySecureStorage()
        ..values[SecureSecret.devicePrivateKey.storageKey] = 'device-key'
        ..values[SecureSecret.internalAccessToken.storageKey] = 'old-access'
        ..values[SecureSecret.internalRefreshToken.storageKey] = 'old-refresh'
        ..unwritable.add(SecureSecret.internalRefreshToken.storageKey);
      final store = SecureSecretStore(backend);

      await expectLater(
        store.replaceAppSessionTokens(
          accessToken: 'new-access',
          refreshToken: 'new-refresh',
        ),
        throwsA(isA<SecureSessionWriteError>()),
      );

      expect(await store.read(SecureSecret.internalAccessToken), isNull);
      expect(await store.read(SecureSecret.internalRefreshToken), isNull);
      expect(await store.read(SecureSecret.devicePrivateKey), 'device-key');
    },
  );
}
