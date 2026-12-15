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

abstract interface class SecretStorePort {
  Future<String?> read(SecureSecret secret);

  Future<void> write(SecureSecret secret, String value);

  Future<void> delete(SecureSecret secret);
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

final class SecureSecretStore implements SecretStorePort {
  SecureSecretStore(this._storage, {String? namespace})
    : _namespace = namespace == null ? null : _validateNamespace(namespace);

  static const backendOnboardingPromptedKey =
      'sanovabase.backend_onboarding_prompted.v2';

  final SecureStoragePort _storage;
  final String? _namespace;

  String _key(String key) => _namespace == null ? key : '$_namespace.$key';

  @override
  Future<String?> read(SecureSecret secret) =>
      _storage.read(_key(secret.storageKey));

  Future<bool> hasBackendSession() async =>
      await read(SecureSecret.internalAccessToken) != null;

  Future<bool> wasBackendOnboardingPrompted() async =>
      await _storage.read(_key(backendOnboardingPromptedKey)) == 'true';

  Future<void> markBackendOnboardingPrompted() =>
      _storage.write(_key(backendOnboardingPromptedKey), 'true');

  Future<void> resetBackendOnboardingPrompted() =>
      _storage.delete(_key(backendOnboardingPromptedKey));

  @override
  Future<void> write(SecureSecret secret, String value) async {
    if (value.isEmpty) {
      throw ArgumentError.value(value, 'value', 'secret must not be empty');
    }
    await _storage.write(_key(secret.storageKey), value);
  }

  @override
  Future<void> delete(SecureSecret secret) =>
      _storage.delete(_key(secret.storageKey));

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
        await _storage.write(_key(entry.key.storageKey), entry.value);
      }
      for (final entry in values.entries) {
        if (await _storage.read(_key(entry.key.storageKey)) != entry.value) {
          throw const SecureSessionWriteError();
        }
      }
    } on Object {
      for (final secret in values.keys) {
        try {
          await _storage.delete(_key(secret.storageKey));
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
      await _storage.delete(_key(secret.storageKey));
    }
    final remaining = <SecureSecret>{};
    for (final secret in targets) {
      if (await _storage.read(_key(secret.storageKey)) != null) {
        remaining.add(secret);
      }
    }
    return SecretDeletionResult(
      deleted: targets.difference(remaining),
      remaining: remaining,
    );
  }

  static String _validateNamespace(String namespace) {
    if (!RegExp(
      r'^crossgram\.account\.(telegram-[1-9][0-9]*|pending-[1-9][0-9]*)$',
    ).hasMatch(namespace)) {
      throw ArgumentError.value(namespace, 'namespace');
    }
    return namespace;
  }
}

/// A view of secure storage scoped to one Telegram account.
///
/// This is deliberately separate from [SecureSecretStore]'s existing device
/// scope so legacy installations keep their current keys. New multi-account
/// runtime graphs can use this view for TDLib encryption keys and account-bound
/// Crossgram credentials without allowing one account to overwrite another.
final class AccountScopedSecureSecretStore implements SecretStorePort {
  AccountScopedSecureSecretStore(this._storage, {required String accountKey})
    : _prefix = _validateAccountKey(accountKey);

  final SecureStoragePort _storage;
  final String _prefix;

  @override
  Future<String?> read(SecureSecret secret) => _storage.read(_keyFor(secret));

  @override
  Future<void> write(SecureSecret secret, String value) {
    if (value.isEmpty) {
      throw ArgumentError.value(value, 'value', 'secret must not be empty');
    }
    return _storage.write(_keyFor(secret), value);
  }

  @override
  Future<void> delete(SecureSecret secret) => _storage.delete(_keyFor(secret));

  Future<SecretDeletionResult> clear({
    Set<SecureSecret> targets = const {
      SecureSecret.devicePrivateKey,
      SecureSecret.tdlibDatabaseEncryptionKey,
      SecureSecret.internalAccessToken,
      SecureSecret.internalRefreshToken,
    },
  }) async {
    for (final secret in targets) {
      await delete(secret);
    }
    final remaining = <SecureSecret>{};
    for (final secret in targets) {
      if (await read(secret) != null) remaining.add(secret);
    }
    return SecretDeletionResult(
      deleted: targets.difference(remaining),
      remaining: remaining,
    );
  }

  String _keyFor(SecureSecret secret) => '$_prefix.${secret.storageKey}';

  static String _validateAccountKey(String accountKey) {
    if (!RegExp(r'^(telegram-[1-9][0-9]*|pending-[1-9][0-9]*)$')
        .hasMatch(accountKey)) {
      throw ArgumentError.value(
        accountKey,
        'accountKey',
        'must be a stable telegram user-id key',
      );
    }
    return 'crossgram.account.$accountKey';
  }
}
