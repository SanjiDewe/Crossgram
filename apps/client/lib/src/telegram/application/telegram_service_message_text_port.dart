import '../domain/telegram_models.dart';

abstract interface class TelegramServiceMessageTextPort {
  Future<String?> resolveServiceMessageText({
    required TelegramServiceMessage service,
    required String locale,
    String? subjectName,
  });
}
