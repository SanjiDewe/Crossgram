final class TelegramInvoiceDraft {
  const TelegramInvoiceDraft({
    required this.currency,
    required this.priceParts,
    required this.title,
    required this.description,
    required this.payload,
    this.providerToken = '',
    this.providerData = '',
    this.startParameter = '',
    this.photoUrl = '',
    this.photoSize = 0,
    this.photoWidth = 0,
    this.photoHeight = 0,
  });

  final String currency;
  final List<TelegramPricePart> priceParts;
  final String title;
  final String description;
  final List<int> payload;
  final String providerToken;
  final String providerData;
  final String startParameter;
  final String photoUrl;
  final int photoSize;
  final int photoWidth;
  final int photoHeight;
}

final class TelegramPricePart {
  const TelegramPricePart({required this.label, required this.amount});

  final String label;
  final int amount;
}

final class TelegramPaymentForm {
  const TelegramPaymentForm({
    required this.id,
    required this.sellerBotUserId,
    required this.kind,
    required this.starCount,
    this.providerUrl,
  });

  final int id;
  final int sellerBotUserId;
  final String kind;
  final int starCount;
  final String? providerUrl;
}

final class TelegramPaymentResult {
  const TelegramPaymentResult({
    required this.success,
    required this.verificationUrl,
  });

  final bool success;
  final String verificationUrl;
}

final class TelegramPaymentCredentials {
  const TelegramPaymentCredentials({
    required this.kind,
    required this.data,
    this.allowSave = false,
  });

  final String kind;
  final String data;
  final bool allowSave;
}

final class TelegramStarPaymentOption {
  const TelegramStarPaymentOption({
    required this.currency,
    required this.amount,
    required this.starCount,
    required this.storeProductId,
    required this.isAdditional,
  });

  final String currency;
  final int amount;
  final int starCount;
  final String storeProductId;
  final bool isAdditional;
}
