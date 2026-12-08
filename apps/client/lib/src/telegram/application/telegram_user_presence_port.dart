import '../domain/telegram_models.dart';

/// Reads the current Telegram presence for a user from the local TDLib session.
abstract interface class TelegramUserPresencePort {
  Future<TelegramUserPresence?> getUserPresence(int userId);
}
