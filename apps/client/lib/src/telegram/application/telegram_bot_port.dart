import '../../features/chat/domain/chat_id.dart';

final class TelegramCallbackQueryAnswer {
  const TelegramCallbackQueryAnswer({
    this.text = '',
    this.showAlert = false,
    this.url,
  });

  final String text;
  final bool showAlert;
  final String? url;
}

abstract interface class TelegramBotPort {
  Future<TelegramCallbackQueryAnswer> getCallbackQueryAnswer({
    required ChatId chatId,
    required int messageId,
    required List<int> data,
  });

  Future<Uri> openWebApp({
    required ChatId chatId,
    required int botUserId,
    required String url,
  });
}
