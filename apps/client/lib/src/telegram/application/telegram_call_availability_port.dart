import '../domain/telegram_models.dart';

abstract interface class TelegramCallAvailabilityPort {
  Future<TelegramCallAvailability> getCallAvailability({required int userId});
}
