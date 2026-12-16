import '../../features/chat/domain/chat_id.dart';
import '../domain/telegram_models.dart';
import 'telegram_client_port.dart';

enum SafeTelegramSendStatus { sent, confirmedNotSent, unknown }

final class SafeTelegramSendResult {
  const SafeTelegramSendResult._(this.status, this.receipt);

  const SafeTelegramSendResult.sent(TelegramSendReceipt receipt)
    : this._(SafeTelegramSendStatus.sent, receipt);

  const SafeTelegramSendResult.confirmedNotSent()
    : this._(SafeTelegramSendStatus.confirmedNotSent, null);

  const SafeTelegramSendResult.unknown()
    : this._(SafeTelegramSendStatus.unknown, null);

  final SafeTelegramSendStatus status;
  final TelegramSendReceipt? receipt;
}

Future<SafeTelegramSendResult> sendTextWithReconciliation({
  required TelegramClientPort telegramClient,
  required ChatId chatId,
  required String text,
  required String idempotencyKey,
  int? messageThreadId,
}) async {
  try {
    final receipt = await telegramClient.sendText(
      chatId: chatId,
      text: text,
      idempotencyKey: idempotencyKey,
      messageThreadId: messageThreadId,
    );
    if (_matches(receipt, chatId, idempotencyKey)) {
      return SafeTelegramSendResult.sent(receipt);
    }
  } on TelegramSendOutcomeUnknown {
    // The adapter could have submitted the message. Reconcile; never resend.
  } on TelegramSendRejected {
    // TDLib authoritatively rejected the attempt. Reconcile without resending.
  }
  return reconcileTextSend(
    telegramClient: telegramClient,
    chatId: chatId,
    idempotencyKey: idempotencyKey,
  );
}

Future<SafeTelegramSendResult> reconcileTextSend({
  required TelegramClientPort telegramClient,
  required ChatId chatId,
  required String idempotencyKey,
}) async {
  try {
    final resolution = await telegramClient.reconcileTextSend(
      chatId: chatId,
      idempotencyKey: idempotencyKey,
    );
    switch (resolution.status) {
      case TelegramSendReconciliationStatus.sent:
        final receipt = resolution.receipt;
        if (receipt != null && _matches(receipt, chatId, idempotencyKey)) {
          return SafeTelegramSendResult.sent(receipt);
        }
        return const SafeTelegramSendResult.unknown();
      case TelegramSendReconciliationStatus.confirmedNotSent:
        return const SafeTelegramSendResult.confirmedNotSent();
      case TelegramSendReconciliationStatus.unknown:
        return const SafeTelegramSendResult.unknown();
    }
  } on Object {
    return const SafeTelegramSendResult.unknown();
  }
}

bool _matches(
  TelegramSendReceipt receipt,
  ChatId chatId,
  String idempotencyKey,
) =>
    receipt.chatId == chatId &&
    receipt.idempotencyKey == idempotencyKey &&
    receipt.messageId > 0;
