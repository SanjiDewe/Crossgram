import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/tdlib_encryption_key_manager.dart';

final class _MemoryStorage implements SecureStoragePort {
  final values = <String, String>{};
  bool corruptWrites = false;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = corruptWrites ? 'corrupt' : value;
  }
}

void main() {
  test('creates, verifies, and reuses one 32-byte TDLib key', () async {
    final storage = _MemoryStorage();
    var generationCount = 0;
    final manager = TdlibEncryptionKeyManager(
      SecureSecretStore(storage),
      randomBytes: () {
        generationCount++;
        return List<int>.generate(32, (index) => index);
      },
    );

    final first = await manager.loadOrCreate();
    final second = await manager.loadOrCreate();

    expect(first, List<int>.generate(32, (index) => index));
    expect(second, first);
    expect(generationCount, 1);
  });

  test('rejects corrupt stored key without replacing it', () async {
    final storage = _MemoryStorage()
      ..values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey] = 'invalid';
    final manager = TdlibEncryptionKeyManager(
      SecureSecretStore(storage),
      randomBytes: () => List<int>.filled(32, 7),
    );

    await expectLater(
      manager.loadOrCreate(),
      throwsA(
        isA<TdlibEncryptionKeyException>().having(
          (error) => error.code,
          'code',
          'stored_key_invalid',
        ),
      ),
    );
  });

  test('fails closed when secure-storage read-back differs', () async {
    final storage = _MemoryStorage()..corruptWrites = true;
    final manager = TdlibEncryptionKeyManager(
      SecureSecretStore(storage),
      randomBytes: () => List<int>.filled(32, 9),
    );

    await expectLater(
      manager.loadOrCreate(),
      throwsA(
        isA<TdlibEncryptionKeyException>().having(
          (error) => error.code,
          'code',
          'key_persistence_failed',
        ),
      ),
    );
    expect(
      storage.values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey],
      isNull,
    );
  });
}
