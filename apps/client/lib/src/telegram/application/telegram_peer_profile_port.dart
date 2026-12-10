import '../domain/telegram_models.dart';

final class TelegramPeerProfileUnavailable implements Exception {
  const TelegramPeerProfileUnavailable();
}

abstract interface class TelegramPeerProfilePort {
  Future<TelegramPeerProfile> getPeerProfile({
    int? chatId,
    int? userId,
    String? username,
  });
}
