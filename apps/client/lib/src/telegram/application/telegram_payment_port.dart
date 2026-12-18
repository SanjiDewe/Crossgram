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

  Future<TelegramPaymentResult> submitPaymentForm({
    required ChatId chatId,
    required int messageId,
    required int paymentFormId,
    TelegramPaymentCredentials? credentials,
    String orderInfoId = '',
    String shippingOptionId = '',
    int tipAmount = 0,
  });

  Future<List<TelegramStarPaymentOption>> getStarPaymentOptions();
}
