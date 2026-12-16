import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';

final class _MemoryStorage implements SecureStoragePort {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  test('account stores cannot read each other secrets', () async {
    final storage = _MemoryStorage();
    final first = AccountScopedSecureSecretStore(
      storage,
      accountKey: 'telegram-1',
    );
    final second = AccountScopedSecureSecretStore(
      storage,
      accountKey: 'telegram-2',
    );

    await first.write(SecureSecret.tdlibDatabaseEncryptionKey, 'key-one');

    expect(await second.read(SecureSecret.tdlibDatabaseEncryptionKey), isNull);
    expect(
      await first.read(SecureSecret.tdlibDatabaseEncryptionKey),
      'key-one',
    );
  });

  test('rejects account keys that could escape the namespace', () {
    expect(
      () => AccountScopedSecureSecretStore(
        _MemoryStorage(),
        accountKey: '../telegram-1',
      ),
      throwsArgumentError,
    );
  });
}
