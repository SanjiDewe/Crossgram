import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/local_telegram_session_destroyer.dart';

final class _MemoryStorage implements SecureStoragePort {
  final values = <String, String>{};
  bool failDeletes = false;

  @override
  Future<void> delete(String key) async {
    if (failDeletes) {
      throw StateError('delete failed');
    }
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

void main() {
  test(
    'deletes configured TDLib directories and encryption key independently',
    () async {
      final root = await Directory.systemTemp.createTemp('sanovabase-tdlib-');
      final database = Directory(
        '${root.path}${Platform.pathSeparator}database',
      );
      final files = Directory('${root.path}${Platform.pathSeparator}files');
      await database.create();
      await files.create();
      await File('${database.path}${Platform.pathSeparator}td.bin')
          .writeAsString('database');
      await File('${files.path}${Platform.pathSeparator}cache.bin')
          .writeAsString('cache');
      final storage = _MemoryStorage()
        ..values[SecureSecret.tdlibDatabaseEncryptionKey.storageKey] = 'secret';
      final destroyer = FilesystemLocalTelegramSessionDestroyer(
        SecureSecretStore(storage),
      );

      final result = await destroyer.destroy(
        _configuration(
          databaseDirectory: database.path,
          filesDirectory: files.path,
        ),
      );

      expect(result.isComplete, isTrue);
      expect(await database.exists(), isFalse);
      expect(await files.exists(), isFalse);
      expect(
        await storage.read(SecureSecret.tdlibDatabaseEncryptionKey.storageKey),
        isNull,
      );
      await root.delete(recursive: true);
    },
  );

  test('reports a key deletion failure without hiding file cleanup', () async {
    final root = await Directory.systemTemp.createTemp('sanovabase-tdlib-');
    final database = Directory('${root.path}${Platform.pathSeparator}database');
    final files = Directory('${root.path}${Platform.pathSeparator}files');
    await database.create();
    await files.create();
    final storage = _MemoryStorage()..failDeletes = true;
    final destroyer = FilesystemLocalTelegramSessionDestroyer(
      SecureSecretStore(storage),
    );

    final result = await destroyer.destroy(
      _configuration(
        databaseDirectory: database.path,
        filesDirectory: files.path,
      ),
    );

    expect(result.databaseDeleted, isTrue);
    expect(result.cacheDeleted, isTrue);
    expect(result.encryptionKeyDeleted, isFalse);
    expect(result.isComplete, isFalse);
    await root.delete(recursive: true);
  });
}

TelegramClientConfiguration _configuration({
  required String databaseDirectory,
  required String filesDirectory,
}) => TelegramClientConfiguration(
  apiId: 1,
  apiHash: 'test',
  databaseDirectory: databaseDirectory,
  filesDirectory: filesDirectory,
  databaseEncryptionKey: const [1],
  systemLanguageCode: 'id',
  deviceModel: 'test',
  systemVersion: 'test',
  applicationVersion: '1',
);
