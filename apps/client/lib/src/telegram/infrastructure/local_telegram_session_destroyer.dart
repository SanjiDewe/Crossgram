import 'dart:io';

import '../../core/security/secure_secret_store.dart';
import '../application/telegram_client_port.dart';
import '../domain/telegram_models.dart';

abstract interface class LocalTelegramSessionDestroyer {
  Future<LocalTelegramDeletionResult> destroy(
    TelegramClientConfiguration configuration,
  );
}

/// Deletes only the local TDLib state that belongs to the configured client.
///
/// The caller is responsible for obtaining explicit unlink confirmation before
/// invoking this destructive operation. Each deletion result is verified so the
/// UI can report a partial cleanup accurately.
final class FilesystemLocalTelegramSessionDestroyer
    implements LocalTelegramSessionDestroyer {
  FilesystemLocalTelegramSessionDestroyer(this._secrets);

  final SecureSecretStore _secrets;

  @override
  Future<LocalTelegramDeletionResult> destroy(
    TelegramClientConfiguration configuration,
  ) async {
    final databasePath = _normalizePath(configuration.databaseDirectory);
    final filesPath = _normalizePath(configuration.filesDirectory);
    final databaseDeleted = await _deleteDirectory(databasePath);
    final cacheDeleted = filesPath == databasePath
        ? databaseDeleted
        : await _deleteDirectory(filesPath);
    // Keep the key whenever any encrypted TDLib data remains. Removing it
    // would make a partial cleanup unrecoverable on the next launch.
    final encryptionKeyDeleted = databaseDeleted && cacheDeleted
        ? await _deleteEncryptionKey()
        : false;
    return LocalTelegramDeletionResult(
      databaseDeleted: databaseDeleted,
      encryptionKeyDeleted: encryptionKeyDeleted,
      cacheDeleted: cacheDeleted,
    );
  }

  Future<bool> _deleteEncryptionKey() async {
    try {
      await _secrets.delete(SecureSecret.tdlibDatabaseEncryptionKey);
      return await _secrets.read(SecureSecret.tdlibDatabaseEncryptionKey) ==
          null;
    } on Object {
      return false;
    }
  }

  static String _normalizePath(String path) => Directory(path).absolute.path;

  static Future<bool> _deleteDirectory(String path) async {
    final directory = Directory(path);
    try {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
      return !await directory.exists();
    } on FileSystemException {
      return false;
    }
  }
}
