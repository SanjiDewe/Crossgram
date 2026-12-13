import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_payment_models.dart';

abstract interface class TelegramPaymentPort {
  Future<void> sendInvoice({
    required ChatId chatId,
    required TelegramInvoiceDraft invoice,
  });

  Future<TelegramPaymentForm> getPaymentForm({
    required ChatId chatId,
    required int messageId,
  });

  Future<List<TelegramStarPaymentOption>> getStarPaymentOptions();
}
