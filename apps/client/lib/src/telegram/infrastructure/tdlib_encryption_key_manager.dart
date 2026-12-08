import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../core/security/secure_secret_store.dart';

final class TdlibEncryptionKeyManager {
  TdlibEncryptionKeyManager(this._secrets, {List<int> Function()? randomBytes})
    : _randomBytes = randomBytes ?? _secureRandomBytes;

  final SecureSecretStore _secrets;
  final List<int> Function() _randomBytes;

  Future<List<int>> loadOrCreate({
    Directory? existingDatabaseDirectory,
    File? creationLockFile,
  }) async {
    if (creationLockFile == null) {
      return _loadOrCreate(existingDatabaseDirectory);
    }

    await creationLockFile.parent.create(recursive: true);
    final lock = await creationLockFile.open(mode: FileMode.append);
    var locked = false;
    try {
      await lock.lock(FileLock.exclusive);
      locked = true;
      return await _loadOrCreate(existingDatabaseDirectory);
    } finally {
      if (locked) await lock.unlock();
      await lock.close();
    }
  }

  /// Explicitly resets only the on-device TDLib state after user confirmation.
  /// The encrypted data is deleted before the key, so a failed deletion never
  /// strands data that could still be opened with the old key.
  Future<void> resetLocalData({
    required Directory databaseDirectory,
    required Directory filesDirectory,
    File? creationLockFile,
  }) async {
    if (creationLockFile == null) {
      await _resetLocalData(databaseDirectory, filesDirectory);
      return;
    }

    await creationLockFile.parent.create(recursive: true);
    final lock = await creationLockFile.open(mode: FileMode.append);
    var locked = false;
    try {
      await lock.lock(FileLock.exclusive);
      locked = true;
      await _resetLocalData(databaseDirectory, filesDirectory);
    } finally {
      if (locked) await lock.unlock();
      await lock.close();
    }
  }

  Future<void> _resetLocalData(
    Directory databaseDirectory,
    Directory filesDirectory,
  ) async {
    final databaseDeleted = await _deleteDirectory(databaseDirectory);
    final filesDeleted =
        filesDirectory.absolute.path == databaseDirectory.absolute.path
        ? databaseDeleted
        : await _deleteDirectory(filesDirectory);
    if (!databaseDeleted || !filesDeleted) {
      throw const TdlibEncryptionKeyException('local_data_reset_failed');
    }

    await _secrets.delete(SecureSecret.tdlibDatabaseEncryptionKey);
    if (await _secrets.read(SecureSecret.tdlibDatabaseEncryptionKey) != null) {
      throw const TdlibEncryptionKeyException('local_data_reset_failed');
    }
  }

  static Future<bool> _deleteDirectory(Directory directory) async {
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
      return !await directory.exists();
    } on FileSystemException {
      return false;
    }
  }

  Future<List<int>> _loadOrCreate(Directory? existingDatabaseDirectory) async {
    final encoded = await _secrets.read(
      SecureSecret.tdlibDatabaseEncryptionKey,
    );
    if (encoded != null) {
      final decoded = _decode(encoded);
      if (decoded.length != 32) {
        throw const TdlibEncryptionKeyException('stored_key_invalid');
      }
      return decoded;
    }

    if (await _hasExistingDatabase(existingDatabaseDirectory)) {
      throw const TdlibEncryptionKeyException(
        'stored_key_missing_for_existing_database',
      );
    }

    final generated = _randomBytes();
    if (generated.length != 32 ||
        generated.any((value) => value < 0 || value > 255)) {
      throw const TdlibEncryptionKeyException('generated_key_invalid');
    }
    final value = base64UrlEncode(generated).replaceAll('=', '');
    await _secrets.write(SecureSecret.tdlibDatabaseEncryptionKey, value);
    final readBack = await _secrets.read(
      SecureSecret.tdlibDatabaseEncryptionKey,
    );
    if (readBack != value) {
      try {
        await _secrets.delete(SecureSecret.tdlibDatabaseEncryptionKey);
      } on Object {
        // The caller still receives a fail-closed result.
      }
      throw const TdlibEncryptionKeyException('key_persistence_failed');
    }
    return List<int>.unmodifiable(generated);
  }

  static Future<bool> _hasExistingDatabase(Directory? directory) async {
    if (directory == null || !await directory.exists()) return false;
    await for (final _ in directory.list(recursive: true, followLinks: false)) {
      return true;
    }
    return false;
  }

  static List<int> _decode(String value) {
    try {
      final padding = '=' * ((4 - value.length % 4) % 4);
      return base64Url.decode('$value$padding');
    } on FormatException {
      throw const TdlibEncryptionKeyException('stored_key_invalid');
    }
  }

  static List<int> _secureRandomBytes() {
    final random = Random.secure();
    return List<int>.generate(32, (_) => random.nextInt(256), growable: false);
  }
}

final class TdlibEncryptionKeyException implements Exception {
  const TdlibEncryptionKeyException(this.code);

  final String code;
}
