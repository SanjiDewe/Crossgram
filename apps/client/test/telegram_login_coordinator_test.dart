import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/device_enrollment.dart';
import 'package:sanovabase_client/src/core/security/telegram_auth_port.dart';
import 'package:sanovabase_client/src/core/security/telegram_login_coordinator.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_identity_reader.dart';

final class FakeAuthorizationLauncher implements ExternalAuthorizationLauncher {
  bool result = true;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri authorizationUrl) async {
    opened.add(authorizationUrl);
    return result;
  }
}

final class FakeTelegramIdentity implements LocalTelegramIdentityReader {
  int userId = 1234567;

  @override
  Future<int> currentTelegramUserId() async => userId;
}

final class FakeTelegramAuth implements TelegramAuthPort {
  final starts = <({String redirectUri, String codeChallenge})>[];
  final exchanges =
      <({String state, String code, String verifier, String redirectUri})>[];
  int completions = 0;
  DateTime now = DateTime.utc(2026, 11, 30);

  @override
  Future<TelegramLoginAttemptContract> startTelegramLogin({
    required String redirectUri,
    required String codeChallenge,
  }) async {
    starts.add((redirectUri: redirectUri, codeChallenge: codeChallenge));
    return TelegramLoginAttemptContract(
      authorizationUrl: Uri.parse(
        'https://oauth.telegram.org/auth?state=server-state',
      ),
      state: 'server-state',
      expiresAt: now.add(const Duration(minutes: 5)),
    );
  }

  @override
  Future<DeviceChallengeContract> exchangeTelegramCode({
    required String state,
    required String code,
    required String codeVerifier,
    required String redirectUri,
    required PendingDeviceEnrollment enrollment,
  }) async {
    exchanges.add((
      state: state,
      code: code,
      verifier: codeVerifier,
      redirectUri: redirectUri,
    ));
    return DeviceChallengeContract(
      challengeId: '123e4567-e89b-42d3-a456-426614174000',
      nonce: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
      expiresAt: now.add(const Duration(minutes: 5)),
      telegramUserId: 1234567,
    );
  }

  @override
  Future<DeviceSessionTokens> completeDeviceEnrollment({
    required PendingDeviceEnrollment enrollment,
    required DeviceChallengeContract challenge,
  }) async {
    completions++;
    return DeviceSessionTokens(
      accessToken: 'access-token',
      accessExpiresAt: now.add(const Duration(minutes: 10)),
      refreshToken: 'refresh-token',
      refreshExpiresAt: now.add(const Duration(days: 30)),
    );
  }
}

TelegramLoginCoordinator coordinator({
  required FakeTelegramAuth auth,
  required FakeAuthorizationLauncher launcher,
  FakeTelegramIdentity? identity,
}) {
  return TelegramLoginCoordinator(
    auth: auth,
    enrollmentFactory: DeviceEnrollmentFactory(),
    authorizationLauncher: launcher,
    localTelegramIdentity: identity ?? FakeTelegramIdentity(),
    redirectUri: Uri.parse('sanovabase://auth/callback'),
    pkceGenerator: PkceGenerator(
      randomBytes: () => List<int>.generate(32, (index) => index),
    ),
    clock: () => auth.now,
  );
}

void main() {
  test('PKCE generator matches a SHA-256 compatibility vector', () async {
    final pair = await PkceGenerator(
      randomBytes: () => List<int>.generate(32, (index) => index),
    ).create();

    expect(pair.verifier, 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8');
    expect(pair.challenge, '6oZqdX5MOLq_qBJ8vppAnT4fk6AP8UiP9zX8-Rev_9A');
  });

  test('starts browser flow and completes only a matching callback', () async {
    final auth = FakeTelegramAuth();
    final launcher = FakeAuthorizationLauncher();
    final subject = coordinator(auth: auth, launcher: launcher);

    await subject.start();

    expect(subject.phase, TelegramLoginPhase.awaitingCallback);
    expect(auth.starts.single.redirectUri, 'sanovabase://auth/callback');
    expect(
      auth.starts.single.codeChallenge,
      '6oZqdX5MOLq_qBJ8vppAnT4fk6AP8UiP9zX8-Rev_9A',
    );
    expect(launcher.opened.single.scheme, 'https');

    await expectLater(
      subject.handleCallback(
        Uri.parse(
          'sanovabase://auth/callback?state=wrong&code=authorization-code',
        ),
      ),
      throwsA(
        isA<TelegramLoginFlowError>().having(
          (error) => error.code,
          'code',
          'login_callback_invalid',
        ),
      ),
    );
    expect(subject.phase, TelegramLoginPhase.awaitingCallback);
    expect(auth.exchanges, isEmpty);

    final tokens = await subject.handleCallback(
      Uri.parse(
        'sanovabase://auth/callback?state=server-state&code=authorization-code',
      ),
    );

    expect(tokens.accessToken, 'access-token');
    expect(auth.exchanges.single.state, 'server-state');
    expect(auth.exchanges.single.code, 'authorization-code');
    expect(
      auth.exchanges.single.verifier,
      'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8',
    );
    expect(auth.completions, 1);
    expect(subject.phase, TelegramLoginPhase.authenticated);
    await expectLater(
      subject.handleCallback(
        Uri.parse('sanovabase://auth/callback?state=server-state&code=replay'),
      ),
      throwsA(isA<TelegramLoginFlowError>()),
    );
    expect(auth.exchanges, hasLength(1));
  });

  test(
    'rejects callback from another URI without consuming the attempt',
    () async {
      final auth = FakeTelegramAuth();
      final subject = coordinator(
        auth: auth,
        launcher: FakeAuthorizationLauncher(),
      );
      await subject.start();

      await expectLater(
        subject.handleCallback(
          Uri.parse('attacker://auth/callback?state=server-state&code=stolen'),
        ),
        throwsA(
          isA<TelegramLoginFlowError>().having(
            (error) => error.code,
            'code',
            'login_callback_uri_mismatch',
          ),
        ),
      );

      expect(subject.phase, TelegramLoginPhase.awaitingCallback);
      expect(auth.exchanges, isEmpty);
    },
  );

  test(
    'launch failure, denial, expiry, and cancellation fail closed',
    () async {
      final launchAuth = FakeTelegramAuth();
      final failedLauncher = FakeAuthorizationLauncher()..result = false;
      final launchFailure = coordinator(
        auth: launchAuth,
        launcher: failedLauncher,
      );
      await expectLater(
        launchFailure.start(),
        throwsA(isA<TelegramLoginFlowError>()),
      );
      expect(launchFailure.phase, TelegramLoginPhase.failed);

      final denialAuth = FakeTelegramAuth();
      final denial = coordinator(
        auth: denialAuth,
        launcher: FakeAuthorizationLauncher(),
      );
      await denial.start();
      await expectLater(
        denial.handleCallback(
          Uri.parse(
            'sanovabase://auth/callback?state=server-state&error=access_denied',
          ),
        ),
        throwsA(isA<TelegramLoginFlowError>()),
      );
      expect(denial.phase, TelegramLoginPhase.failed);
      expect(denialAuth.exchanges, isEmpty);

      final expiryAuth = FakeTelegramAuth();
      final expiry = coordinator(
        auth: expiryAuth,
        launcher: FakeAuthorizationLauncher(),
      );
      await expiry.start();
      expiryAuth.now = expiryAuth.now.add(const Duration(minutes: 6));
      await expectLater(
        expiry.handleCallback(
          Uri.parse('sanovabase://auth/callback?state=server-state&code=late'),
        ),
        throwsA(isA<TelegramLoginFlowError>()),
      );
      expect(expiry.phase, TelegramLoginPhase.failed);

      final cancelAuth = FakeTelegramAuth();
      final cancelled = coordinator(
        auth: cancelAuth,
        launcher: FakeAuthorizationLauncher(),
      );
      await cancelled.start();
      cancelled.cancel();
      expect(cancelled.phase, TelegramLoginPhase.cancelled);
      expect(cancelAuth.exchanges, isEmpty);
    },
  );

  test('OIDC identity must match the local TDLib account', () async {
    final auth = FakeTelegramAuth();
    final identity = FakeTelegramIdentity()..userId = 7654321;
    final subject = coordinator(
      auth: auth,
      launcher: FakeAuthorizationLauncher(),
      identity: identity,
    );
    await subject.start();

    await expectLater(
      subject.handleCallback(
        Uri.parse(
          'sanovabase://auth/callback?state=server-state&code=authorization-code',
        ),
      ),
      throwsA(
        isA<TelegramLoginFlowError>().having(
          (error) => error.code,
          'code',
          'telegram_identity_mismatch',
        ),
      ),
    );

    expect(auth.exchanges, hasLength(1));
    expect(auth.completions, 0);
    expect(subject.phase, TelegramLoginPhase.failed);
  });
}
