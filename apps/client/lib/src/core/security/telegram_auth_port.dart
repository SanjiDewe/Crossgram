import 'device_enrollment.dart';

final class TelegramLoginAttemptContract {
  const TelegramLoginAttemptContract({
    required this.authorizationUrl,
    required this.state,
    required this.expiresAt,
  });

  final Uri authorizationUrl;
  final String state;
  final DateTime expiresAt;
}

final class DeviceChallengeContract {
  const DeviceChallengeContract({
    required this.challengeId,
    required this.nonce,
    required this.expiresAt,
    required this.telegramUserId,
  });

  final String challengeId;
  final String nonce;
  final DateTime expiresAt;
  final int telegramUserId;
}

final class DeviceSessionTokens {
  const DeviceSessionTokens({
    required this.accessToken,
    required this.accessExpiresAt,
    required this.refreshToken,
    required this.refreshExpiresAt,
  });

  final String accessToken;
  final DateTime accessExpiresAt;
  final String refreshToken;
  final DateTime refreshExpiresAt;
}

abstract interface class TelegramAuthPort {
  Future<TelegramLoginAttemptContract> startTelegramLogin({
    required String redirectUri,
    required String codeChallenge,
  });

  Future<DeviceChallengeContract> exchangeTelegramCode({
    required String state,
    required String code,
    required String codeVerifier,
    required String redirectUri,
    required PendingDeviceEnrollment enrollment,
  });

  Future<DeviceSessionTokens> completeDeviceEnrollment({
    required PendingDeviceEnrollment enrollment,
    required DeviceChallengeContract challenge,
  });
}
