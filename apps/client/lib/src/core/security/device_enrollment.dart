import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'secure_secret_store.dart';

final class DeviceEnrollmentError implements Exception {
  const DeviceEnrollmentError(this.code);

  final String code;

  @override
  String toString() => 'DeviceEnrollmentError($code)';
}

final class PendingDeviceEnrollment {
  PendingDeviceEnrollment._({
    required List<int> privateSeed,
    required List<int> publicKey,
    required this._algorithm,
  }) : _privateSeed = List<int>.unmodifiable(privateSeed),
       _publicKey = List<int>.unmodifiable(publicKey);

  final List<int> _privateSeed;
  final List<int> _publicKey;
  final Ed25519 _algorithm;

  String get encodedPublicKey => _base64Url(_publicKey);

  Future<String> signChallenge({
    required String challengeId,
    required String encodedNonce,
  }) async {
    final challengeBytes = _uuidBytes(challengeId);
    final nonce = _decodeBase64Url(encodedNonce, expectedLength: 32);
    final payload = <int>[
      ...utf8.encode('sanovabase-device-proof-v1\u0000'),
      ...challengeBytes,
      ...nonce,
    ];
    final keyPair = await _algorithm.newKeyPairFromSeed(_privateSeed);
    final signature = await _algorithm.sign(payload, keyPair: keyPair);
    return _base64Url(signature.bytes);
  }

  Future<void> persistSession({
    required SecureSecretStore secrets,
    required String accessToken,
    required String refreshToken,
  }) {
    return secrets.replaceDeviceSession(
      devicePrivateKey: _base64Url(_privateSeed),
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  static List<int> _uuidBytes(String value) {
    final normalized = value.replaceAll('-', '');
    if (!RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(normalized)) {
      throw const DeviceEnrollmentError('challenge_id_invalid');
    }
    return List<int>.generate(
      16,
      (index) =>
          int.parse(normalized.substring(index * 2, index * 2 + 2), radix: 16),
      growable: false,
    );
  }

  static List<int> _decodeBase64Url(
    String value, {
    required int expectedLength,
  }) {
    try {
      final decoded = base64Url.decode(base64Url.normalize(value));
      if (decoded.length != expectedLength) {
        throw const DeviceEnrollmentError('challenge_nonce_invalid');
      }
      return decoded;
    } on DeviceEnrollmentError {
      rethrow;
    } on FormatException {
      throw const DeviceEnrollmentError('challenge_nonce_invalid');
    }
  }

  static String _base64Url(List<int> value) =>
      base64Url.encode(value).replaceAll('=', '');
}

final class DeviceEnrollmentFactory {
  DeviceEnrollmentFactory({Ed25519? algorithm})
    : _algorithm = algorithm ?? Ed25519();

  final Ed25519 _algorithm;

  Future<PendingDeviceEnrollment> create() async {
    final keyPair = await _algorithm.newKeyPair();
    final privateSeed = await keyPair.extractPrivateKeyBytes();
    final publicKey = (await keyPair.extractPublicKey()).bytes;
    if (privateSeed.length != 32 || publicKey.length != 32) {
      throw const DeviceEnrollmentError('generated_key_invalid');
    }
    return PendingDeviceEnrollment._(
      privateSeed: Uint8List.fromList(privateSeed),
      publicKey: Uint8List.fromList(publicKey),
      algorithm: _algorithm,
    );
  }
}
