/// A locally known Telegram account.
///
/// This is metadata only. Authentication state and TDLib data are stored in
/// the account's isolated storage namespace; this object must never contain a
/// phone number, API hash, session token, or encryption key.
final class TelegramAccountProfile {
  const TelegramAccountProfile({
    required this.accountKey,
    required this.userId,
    required this.displayName,
    this.username,
    this.avatarLocalPath,
    this.lastUsedAt,
  });

  final String accountKey;
  final int userId;
  final String displayName;
  final String? username;
  final String? avatarLocalPath;
  final DateTime? lastUsedAt;

  TelegramAccountProfile copyWith({
    String? displayName,
    String? username,
    String? avatarLocalPath,
    DateTime? lastUsedAt,
  }) => TelegramAccountProfile(
    accountKey: accountKey,
    userId: userId,
    displayName: displayName ?? this.displayName,
    username: username ?? this.username,
    avatarLocalPath: avatarLocalPath ?? this.avatarLocalPath,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );

  Map<String, Object?> toJson() => {
    'accountKey': accountKey,
    'userId': userId,
    'displayName': displayName,
    if (username != null) 'username': username,
    if (avatarLocalPath != null) 'avatarLocalPath': avatarLocalPath,
    if (lastUsedAt != null) 'lastUsedAt': lastUsedAt!.toUtc().toIso8601String(),
  };

  static TelegramAccountProfile? fromJson(Object? value) {
    if (value is! Map) return null;
    final accountKey = value['accountKey'];
    final userId = value['userId'];
    final displayName = value['displayName'];
    if (accountKey is! String ||
        accountKey.isEmpty ||
        userId is! num ||
        userId <= 0 ||
        displayName is! String ||
        displayName.isEmpty) {
      return null;
    }
    final rawDate = value['lastUsedAt'];
    final parsedDate = rawDate is String ? DateTime.tryParse(rawDate) : null;
    return TelegramAccountProfile(
      accountKey: accountKey,
      userId: userId.toInt(),
      displayName: displayName,
      username: value['username'] is String
          ? value['username'] as String
          : null,
      avatarLocalPath: value['avatarLocalPath'] is String
          ? value['avatarLocalPath'] as String
          : null,
      lastUsedAt: parsedDate,
    );
  }
}
