import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';

final class TelegramContactDraft {
  const TelegramContactDraft({
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
  });

  final String firstName;
  final String lastName;
  final String phoneNumber;
}

final class TelegramLocationDraft {
  const TelegramLocationDraft({
    required this.latitude,
    required this.longitude,
    this.livePeriod = 0,
  });

  final double latitude;
  final double longitude;

  /// Duration in seconds; zero sends a static location.
  final int livePeriod;
}

abstract interface class TelegramChatContentPort {
  Future<TelegramSendReceipt> sendContact({
    required ChatId chatId,
    required TelegramContactDraft contact,
    required String idempotencyKey,
    int? messageThreadId,
  });

  Future<TelegramSendReceipt> sendLocation({
    required ChatId chatId,
    required TelegramLocationDraft location,
    required String idempotencyKey,
    int? messageThreadId,
  });
}
