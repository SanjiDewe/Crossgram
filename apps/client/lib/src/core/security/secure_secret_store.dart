import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum SecureSecret {
  devicePrivateKey('device_private_key'),
  tdlibDatabaseEncryptionKey('tdlib_database_encryption_key'),
  internalAccessToken('internal_access_token'),
  internalRefreshToken('internal_refresh_token');

  const SecureSecret(this.storageKey);

  final String storageKey;
}

abstract interface class SecureStoragePort {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

final class FlutterSecureStoragePort implements SecureStoragePort {
  FlutterSecureStoragePort({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

final class SecretDeletionResult {
  const SecretDeletionResult({required this.deleted, required this.remaining});

  final Set<SecureSecret> deleted;
  final Set<SecureSecret> remaining;

  bool get isComplete => remaining.isEmpty;
}

final class SecureSessionWriteError implements Exception {
  const SecureSessionWriteError();

  @override
  String toString() => 'SecureSessionWriteError()';
}

final class SecureSecretStore {
  SecureSecretStore(this._storage);

  static const backendOnboardingPromptedKey =
      'sanovabase.backend_onboarding_prompted.v2';

  final SecureStoragePort _storage;

  Future<String?> read(SecureSecret secret) => _storage.read(secret.storageKey);

  Future<bool> hasBackendSession() async =>
      await read(SecureSecret.internalAccessToken) != null;

  Future<bool> wasBackendOnboardingPrompted() async =>
      await _storage.read(backendOnboardingPromptedKey) == 'true';

  Future<void> markBackendOnboardingPrompted() =>
      _storage.write(backendOnboardingPromptedKey, 'true');

  Future<void> resetBackendOnboardingPrompted() =>
      _storage.delete(backendOnboardingPromptedKey);

  Future<void> write(SecureSecret secret, String value) async {
    if (value.isEmpty) {
      throw ArgumentError.value(value, 'value', 'secret must not be empty');
    }
    await _storage.write(secret.storageKey, value);
  }

  Future<void> delete(SecureSecret secret) =>
      _storage.delete(secret.storageKey);

  /// Replaces the device-bound app session and verifies storage read-back.
  ///
  /// A partial write is unusable and unsafe, so all three authentication
  /// credentials are removed while the unrelated TDLib key is preserved.
  Future<void> replaceDeviceSession({
    required String devicePrivateKey,
    required String accessToken,
    required String refreshToken,
  }) {
    return _replaceAndVerify({
      SecureSecret.devicePrivateKey: devicePrivateKey,
      SecureSecret.internalAccessToken: accessToken,
      SecureSecret.internalRefreshToken: refreshToken,
    });
  }

  /// Rotates app tokens while retaining the already-bound Device Key.
  Future<void> replaceAppSessionTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    return _replaceAndVerify({
      SecureSecret.internalAccessToken: accessToken,
      SecureSecret.internalRefreshToken: refreshToken,
    });
  }

  Future<void> _replaceAndVerify(Map<SecureSecret, String> values) async {
    if (values.values.any((value) => value.isEmpty)) {
      throw ArgumentError('session values must not be empty');
    }
    try {
      for (final entry in values.entries) {
        await _storage.write(entry.key.storageKey, entry.value);
      }
      for (final entry in values.entries) {
        if (await _storage.read(entry.key.storageKey) != entry.value) {
          throw const SecureSessionWriteError();
        }
      }
    } on Object {
      for (final secret in values.keys) {
        try {
          await _storage.delete(secret.storageKey);
        } on Object {
          // Continue attempting deletion of every partial credential.
        }
      }
      throw const SecureSessionWriteError();
    }
  }

  /// Ordinary logout retains TDLib and installation key material.
  Future<SecretDeletionResult> clearAppSession() => _deleteAndVerify({
    SecureSecret.internalAccessToken,
    SecureSecret.internalRefreshToken,
  });

  /// Destructive unlink removes every Sanovabase/TDLib secret on this install.
  Future<SecretDeletionResult> clearForUnlink({
    bool preserveTdlibEncryptionKey = false,
  }) {
    final targets = SecureSecret.values.toSet();
    if (preserveTdlibEncryptionKey) {
      targets.remove(SecureSecret.tdlibDatabaseEncryptionKey);
    }
    return _deleteAndVerify(targets);
  }

  Future<SecretDeletionResult> _deleteAndVerify(
    Set<SecureSecret> targets,
  ) async {
    for (final secret in targets) {
      await _storage.delete(secret.storageKey);
    }
    final remaining = <SecureSecret>{};
    for (final secret in targets) {
      if (await _storage.read(secret.storageKey) != null) {
        remaining.add(secret);
      }
    }
    return SecretDeletionResult(
      deleted: targets.difference(remaining),
      remaining: remaining,
    );
  }
}
