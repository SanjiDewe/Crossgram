import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/device_request_signer.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';

const _accessToken =
    'e30.eyJzaWQiOiIxMjNlNDU2Ny1lODliLTQyZDMtYTQ1Ni00MjY2MTQxNzQwMDAifQ.signature';
const _privateKey =
    'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8'; // gitleaks:allow
const _refreshToken = 'refresh-token-value';
const _pythonPyJwtVector =
    'eyJhbGciOiJFZERTQSIsInR5cCI6IkpXVCJ9.'
    'eyJpYXQiOjE3OTU5NDg4MDAsImp0aSI6ImZpeGVkLWp0aSIsImh0bSI6IlBPU1QiLCJodHUiOiIvdjEvdHJhbnNsYXRpb24vcmVxdWVzdHMiLCJhdGgiOiJZYTFkNmlFaVFpOG1HUGY1ZGhfRjRXY3g0a2laYkprci1MUjNCMjlrLVI0Iiwic2lkIjoiMTIzZTQ1NjctZTg5Yi00MmQzLWE0NTYtNDI2NjE0MTc0MDAwIn0.'
    'ohd57IqwG3JNQLxc2aeNVeKLqxLPiej2SPMz-Uhu7R9XpsAbGAAoyvXlY2vLkCnHP4GCILz2t-hCf10iErNwAw';

final class MemoryStorage implements SecureStoragePort {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

SecureSecretStore populatedSecrets() {
  final storage = MemoryStorage()
    ..values[SecureSecret.internalAccessToken.storageKey] = _accessToken
    ..values[SecureSecret.internalRefreshToken.storageKey] = _refreshToken
    ..values[SecureSecret.devicePrivateKey.storageKey] = _privateKey;
  return SecureSecretStore(storage);
}

void main() {
  test('matches the backend Python/PyJWT EdDSA compatibility vector', () async {
    final signer = DeviceRequestSigner(
      secrets: populatedSecrets(),
      clock: () =>
          DateTime.fromMillisecondsSinceEpoch(1795948800 * 1000, isUtc: true),
      jtiFactory: () => 'fixed-jti',
    );

    final authorization = await signer.authorize(
      method: 'post',
      target: '/v1/translation/requests',
    );

    expect(authorization.accessToken, _accessToken);
    expect(authorization.proof, _pythonPyJwtVector);
  });

  test('proof signature and every request binding claim verify', () async {
    final seed = List<int>.generate(32, (index) => index);
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPairFromSeed(seed);
    final publicKey = await keyPair.extractPublicKey();
    final signer = DeviceRequestSigner(
      secrets: populatedSecrets(),
      clock: () =>
          DateTime.fromMillisecondsSinceEpoch(1795948800 * 1000, isUtc: true),
      jtiFactory: () => 'fixed-jti',
      algorithm: algorithm,
    );

    final authorization = await signer.authorize(
      method: 'POST',
      target: '/v1/translation/requests',
    );
    final segments = authorization.proof.split('.');
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(segments[1]))),
    ) as Map<String, Object?>;
    final valid = await algorithm.verify(
      utf8.encode('${segments[0]}.${segments[1]}'),
      signature: Signature(
        base64Url.decode(base64Url.normalize(segments[2])),
        publicKey: publicKey,
      ),
    );

    expect(valid, isTrue);
    expect(claims, {
      'iat': 1795948800,
      'jti': 'fixed-jti',
      'htm': 'POST',
      'htu': '/v1/translation/requests',
      'ath': 'Ya1d6iEiQi8mGPf5dh_F4Wcx4kiZbJkr-LR3B29k-R4',
      'sid': '123e4567-e89b-42d3-a456-426614174000',
    });
  });

  test('refresh proof matches the backend Python/PyJWT vector', () async {
    final signer = DeviceRequestSigner(
      secrets: populatedSecrets(),
      clock: () =>
          DateTime.fromMillisecondsSinceEpoch(1795948800 * 1000, isUtc: true),
      jtiFactory: () => 'refresh-jti',
    );

    final authorization = await signer.authorizeRefresh();

    expect(authorization.refreshToken, _refreshToken);
    expect(
      authorization.proof,
      'eyJhbGciOiJFZERTQSIsInR5cCI6IkpXVCJ9.'
      'eyJpYXQiOjE3OTU5NDg4MDAsImp0aSI6InJlZnJlc2gtanRpIiwiaHRtIjoiUE9TVCIsImh0dSI6Ii92MS9hdXRoL3JlZnJlc2giLCJydGgiOiI1bEFKOXVDdW44SUVyY3R6b2dqMlBGZ3JlRG05NV82RGJhTnFQZmF1ZW9VIiwic2lkIjoiMTIzZTQ1NjctZTg5Yi00MmQzLWE0NTYtNDI2NjE0MTc0MDAwIn0.'
      'oCC366Dt6qYGzaYArXm-CEHWApzWymsEreQP1NAYrsP28C-6ScFrQ21fORC_1usP3n6CqCTC4dDEV3j310OaDg',
    );
  });

  test('requires both secure access token and device private key', () async {
    final storage = MemoryStorage();
    final signer = DeviceRequestSigner(secrets: SecureSecretStore(storage));

    await expectLater(
      signer.authorize(method: 'POST', target: '/v1/translation/requests'),
      throwsA(
        isA<MissingDeviceCredentialError>().having(
          (error) => error.code,
          'code',
          'access_token_missing',
        ),
      ),
    );
    storage.values[SecureSecret.internalAccessToken.storageKey] = _accessToken;
    await expectLater(
      signer.authorize(method: 'POST', target: '/v1/translation/requests'),
      throwsA(
        isA<MissingDeviceCredentialError>().having(
          (error) => error.code,
          'code',
          'device_key_missing',
        ),
      ),
    );
  });

  test(
    'rejects malformed access token session binding and private key',
    () async {
      final malformedTokenStorage = MemoryStorage()
        ..values[SecureSecret.internalAccessToken.storageKey] = 'not-a-jwt'
        ..values[SecureSecret.devicePrivateKey.storageKey] = _privateKey;
      final malformedKeyStorage = MemoryStorage()
        ..values[SecureSecret.internalAccessToken.storageKey] = _accessToken
        ..values[SecureSecret.devicePrivateKey.storageKey] = 'AQID';

      await expectLater(
        DeviceRequestSigner(secrets: SecureSecretStore(malformedTokenStorage))
            .authorize(method: 'POST', target: '/target'),
        throwsA(isA<MissingDeviceCredentialError>()),
      );
      await expectLater(
        DeviceRequestSigner(secrets: SecureSecretStore(malformedKeyStorage))
            .authorize(method: 'POST', target: '/target'),
        throwsA(
          isA<MissingDeviceCredentialError>().having(
            (error) => error.code,
            'code',
            'device_key_invalid',
          ),
        ),
      );
    },
  );
}
