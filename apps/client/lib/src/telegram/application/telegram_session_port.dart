final class TelegramActiveSession {
  const TelegramActiveSession({
    required this.id,
    required this.applicationName,
    required this.applicationVersion,
    required this.deviceModel,
    required this.platform,
    required this.systemVersion,
    required this.lastActiveUnixSeconds,
    required this.isCurrent,
    this.ipAddress,
    this.country,
  });

  final int id;
  final String applicationName;
  final String applicationVersion;
  final String deviceModel;
  final String platform;
  final String systemVersion;
  final int lastActiveUnixSeconds;
  final bool isCurrent;
  final String? ipAddress;
  final String? country;
}

abstract interface class TelegramSessionPort {
  Future<List<TelegramActiveSession>> loadActiveSessions();

  Future<void> terminateSession({required int sessionId});
}
