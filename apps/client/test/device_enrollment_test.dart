import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/device_enrollment.dart';

void main() {
  test(
    'generates a 32-byte Ed25519 key pair and backend-compatible proof',
    () async {
      final enrollment = await DeviceEnrollmentFactory().create();
      final nonce = List<int>.generate(32, (index) => 255 - index);
      final encodedNonce = base64Url.encode(nonce).replaceAll('=', '');
      const challengeId = '123e4567-e89b-42d3-a456-426614174000';

      final encodedSignature = await enrollment.signChallenge(
        challengeId: challengeId,
        encodedNonce: encodedNonce,
      );

      final publicKey = SimplePublicKey(
        base64Url.decode(base64Url.normalize(enrollment.encodedPublicKey)),
        type: KeyPairType.ed25519,
      );
      final payload = <int>[
        ...utf8.encode('sanovabase-device-proof-v1\u0000'),
        ...const [
          0x12,
          0x3e,
          0x45,
          0x67,
          0xe8,
          0x9b,
          0x42,
          0xd3,
          0xa4,
          0x56,
          0x42,
          0x66,
          0x14,
          0x17,
          0x40,
          0x00,
        ],
        ...nonce,
      ];
      final valid = await Ed25519().verify(
        payload,
        signature: Signature(
          base64Url.decode(base64Url.normalize(encodedSignature)),
          publicKey: publicKey,
        ),
      );

      expect(valid, isTrue);
      expect(publicKey.bytes, hasLength(32));
    },
  );

  test('rejects malformed challenge identifiers and nonce values', () async {
    final enrollment = await DeviceEnrollmentFactory().create();

    await expectLater(
      enrollment.signChallenge(
        challengeId: 'not-a-uuid',
        encodedNonce: base64Url.encode(List<int>.filled(32, 1)),
      ),
      throwsA(
        isA<DeviceEnrollmentError>().having(
          (error) => error.code,
          'code',
          'challenge_id_invalid',
        ),
      ),
    );
    await expectLater(
      enrollment.signChallenge(
        challengeId: '123e4567-e89b-42d3-a456-426614174000',
        encodedNonce: 'AQID',
      ),
      throwsA(
        isA<DeviceEnrollmentError>().having(
          (error) => error.code,
          'code',
          'challenge_nonce_invalid',
        ),
      ),
    );
  });
}
