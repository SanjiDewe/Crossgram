import '../domain/telegram_secret_chat_models.dart';

abstract interface class TelegramSecretChatPort {
  Future<TelegramSecretChat> createNewSecretChat({required int userId});

  Future<TelegramSecretChat> acceptSecretChat({required int secretChatId});

  Future<void> closeSecretChat({required int secretChatId});

  Future<void> setMessageTtl({required int chatId, required int seconds});
}
