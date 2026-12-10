import '../domain/telegram_models.dart';

abstract interface class TelegramCallPort {
  Future<int> createCall({
    required int userId,
    required TelegramCallProtocol protocol,
    bool isVideo = false,
  });

  Future<void> acceptCall({
    required int callId,
    required TelegramCallProtocol protocol,
  });

  Future<void> sendCallSignalingData({
    required int callId,
    required List<int> data,
  });

  Future<void> discardCall({
    required int callId,
    bool isDisconnected = false,
    String inviteLink = '',
    int durationSeconds = 0,
    bool isVideo = false,
    int connectionId = 0,
  });
}
