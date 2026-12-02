import 'dart:convert';
import 'dart:math';

import '../../core/security/secure_secret_store.dart';

final class TdlibEncryptionKeyManager {
  TdlibEncryptionKeyManager(this._secrets, {List<int> Function()? randomBytes})
    : _randomBytes = randomBytes ?? _secureRandomBytes;

  final SecureSecretStore _secrets;
  final List<int> Function() _randomBytes;

  Future<List<int>> loadOrCreate() async {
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
