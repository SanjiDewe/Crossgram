import '../../../core/network/json_http_transport.dart';
import '../../../core/security/authenticated_request_signer.dart';

final class BackendPaymentApiError implements Exception {
  const BackendPaymentApiError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendPaymentApiError($code, $statusCode)';
}

final class PaymentInvoiceSnapshot {
  const PaymentInvoiceSnapshot({
    required this.id,
    required this.planCode,
    required this.status,
    required this.completionMode,
    required this.network,
    required this.asset,
    required this.tokenContract,
    required this.recipientAddress,
    required this.fiatCurrency,
    required this.fiatAmount,
    required this.quotedAssetPerFiat,
    required this.expectedReceivedAmount,
    required this.networkFeeAmount,
    required this.transferAmount,
    required this.priceSource,
    required this.priceObservedAt,
    required this.createdAt,
    required this.expiresAt,
    required this.completedAt,
    required this.entitlementStatus,
    required this.waitingPosition,
    required this.transactionHashes,
  });

  final String id;
  final String planCode;
  final String status;
  final String? completionMode;
  final String network;
  final String asset;
  final String? tokenContract;
  final String recipientAddress;
  final String fiatCurrency;
  final String fiatAmount;
  final String quotedAssetPerFiat;
  final String expectedReceivedAmount;
  final String networkFeeAmount;
  final String transferAmount;
  final String priceSource;
  final DateTime priceObservedAt;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? completedAt;
  final String? entitlementStatus;
  final int? waitingPosition;
  final List<String> transactionHashes;
}

final class PaymentHistory {
  const PaymentHistory({
    required this.serverTime,
    required this.invoiceValiditySeconds,
    required this.invoices,
  });

  final DateTime serverTime;
  final int invoiceValiditySeconds;
  final List<PaymentInvoiceSnapshot> invoices;
}

final class BackendPaymentApi {
  factory BackendPaymentApi({
    required Uri baseUri,
    required JsonHttpGetTransport transport,
    required AuthenticatedRequestSigner signer,
  }) => BackendPaymentApi._(_validatedBaseUri(baseUri), transport, signer);

  const BackendPaymentApi._(this._baseUri, this._transport, this._signer);

  final Uri _baseUri;
  final JsonHttpGetTransport _transport;
  final AuthenticatedRequestSigner _signer;

  Future<PaymentHistory> fetchHistory() async {
    const target = '/v1/payments/invoices';
    final auth = await _signer.authorize(method: 'GET', target: target);
    final response = await _transport.get(
      uri: _baseUri.resolve(target.substring(1)),
      headers: {
        'Authorization': 'DPoP ${auth.accessToken}',
        'DPoP': auth.proof,
      },
    );
    if (response.statusCode != 200) {
      throw BackendPaymentApiError(
        'payment_history_request_failed',
        statusCode: response.statusCode,
      );
    }
    try {
      final body = _object(response.body);
      final serverTime = _dateTime(body['server_time']);
      final validity = body['invoice_validity_seconds'];
      final invoiceJson = body['invoices'];
      if (serverTime == null ||
          validity != 1800 ||
          invoiceJson is! List<Object?> ||
          invoiceJson.length > 50) {
        throw const FormatException('invalid payment history');
      }
      return PaymentHistory(
        serverTime: serverTime,
        invoiceValiditySeconds: validity as int,
        invoices: invoiceJson
            .map((item) => decodeInvoice(_object(item)))
            .toList(growable: false),
      );
    } on Object {
      throw const BackendPaymentApiError('invalid_payment_history_response');
    }
  }

  static PaymentInvoiceSnapshot decodeInvoice(Map<String, Object?> value) {
    final id = value['id'];
    final planCode = value['plan_code'];
    final status = value['status'];
    final completionMode = value['completion_mode'];
    final network = value['network'];
    final asset = value['asset'];
    final tokenContract = value['token_contract'];
    final recipientAddress = value['recipient_address'];
    final fiatCurrency = value['fiat_currency'];
    final priceSource = value['price_source'];
    final createdAt = _dateTime(value['created_at']);
    final expiresAt = _dateTime(value['expires_at']);
    final priceObservedAt = _dateTime(value['price_observed_at']);
    final completedAt = value['completed_at'] == null
        ? null
        : _dateTime(value['completed_at']);
    final entitlementStatus = value['entitlement_status'];
    final waitingPosition = value['waiting_position'];
    final hashesJson = value['transaction_hashes'];
    final knownStatus = {
      'pending',
      'expired',
      'complete',
      'manual_review',
      'verification_failed',
    }.contains(status);
    final completionIsValid = status == 'complete'
        ? completionMode == 'chain' || completionMode == 'manual'
        : completionMode == null;
    final knownEntitlement =
        entitlementStatus == null ||
        {
          'active',
          'queued',
          'expired',
          'paid_waiting_capacity',
          'promoted',
        }.contains(entitlementStatus);
    if (id is! String ||
        id.isEmpty ||
        planCode is! String ||
        planCode.isEmpty ||
        !knownStatus ||
        !completionIsValid ||
        network is! String ||
        network.isEmpty ||
        asset is! String ||
        asset.isEmpty ||
        (tokenContract != null && tokenContract is! String) ||
        recipientAddress is! String ||
        recipientAddress.isEmpty ||
        fiatCurrency is! String ||
        fiatCurrency.isEmpty ||
        priceSource is! String ||
        priceSource.isEmpty ||
        createdAt == null ||
        expiresAt == null ||
        priceObservedAt == null ||
        expiresAt.difference(createdAt) != const Duration(minutes: 30) ||
        (completedAt != null && status != 'complete') ||
        !knownEntitlement ||
        (waitingPosition != null && waitingPosition is! int) ||
        (entitlementStatus == 'paid_waiting_capacity') !=
            (waitingPosition is int && waitingPosition > 0) ||
        hashesJson is! List<Object?>) {
      throw const FormatException('invalid payment invoice');
    }
    final fiatAmount = _decimal(value['fiat_amount'], positive: true);
    final quoted = _decimal(value['quoted_asset_per_fiat'], positive: true);
    final expected = _decimal(
      value['expected_received_amount'],
      positive: true,
    );
    final fee = _decimal(value['network_fee_amount'], positive: false);
    final transfer = _decimal(value['transfer_amount'], positive: true);
    if (_decimalUnits(transfer) !=
        _decimalUnits(expected) + _decimalUnits(fee)) {
      throw const FormatException('invalid fee-inclusive transfer amount');
    }
    final hashes = hashesJson
        .map((item) {
          if (item is! String || item.isEmpty) {
            throw const FormatException('invalid transaction hash');
          }
          return item;
        })
        .toList(growable: false);
    if (hashes.toSet().length != hashes.length) {
      throw const FormatException('duplicate transaction hash');
    }
    return PaymentInvoiceSnapshot(
      id: id,
      planCode: planCode,
      status: status as String,
      completionMode: completionMode as String?,
      network: network,
      asset: asset,
      tokenContract: tokenContract as String?,
      recipientAddress: recipientAddress,
      fiatCurrency: fiatCurrency,
      fiatAmount: fiatAmount,
      quotedAssetPerFiat: quoted,
      expectedReceivedAmount: expected,
      networkFeeAmount: fee,
      transferAmount: transfer,
      priceSource: priceSource,
      priceObservedAt: priceObservedAt,
      createdAt: createdAt,
      expiresAt: expiresAt,
      completedAt: completedAt,
      entitlementStatus: entitlementStatus as String?,
      waitingPosition: waitingPosition as int?,
      transactionHashes: hashes,
    );
  }

  static String _decimal(Object? value, {required bool positive}) {
    if (value is! String ||
        !RegExp(r'^(0|[1-9]\d*)(\.\d{1,18})?$').hasMatch(value)) {
      throw const FormatException('invalid decimal amount');
    }
    final units = _decimalUnits(value);
    if (positive ? units <= BigInt.zero : units < BigInt.zero) {
      throw const FormatException('invalid decimal sign');
    }
    return value;
  }

  static BigInt _decimalUnits(String value) {
    final parts = value.split('.');
    final fraction = parts.length == 1 ? '' : parts[1];
    return BigInt.parse('${parts[0]}${fraction.padRight(18, '0')}');
  }

  static DateTime? _dateTime(Object? value) {
    if (value is! String || (!value.endsWith('Z') && !value.contains('+'))) {
      return null;
    }
    return DateTime.tryParse(value)?.toUtc();
  }

  static Map<String, Object?> _object(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const FormatException('expected object');
    }
    return value;
  }

  static Uri _validatedBaseUri(Uri value) {
    final isLoopback =
        value.host == '127.0.0.1' ||
        value.host == 'localhost' ||
        value.host == '::1';
    if (!value.hasScheme ||
        !value.hasAuthority ||
        (value.scheme != 'https' && !(value.scheme == 'http' && isLoopback)) ||
        (value.path.isNotEmpty && value.path != '/') ||
        value.hasQuery ||
        value.hasFragment ||
        value.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        value,
        'baseUri',
        'must be a safe backend origin',
      );
    }
    return value.replace(path: '/');
  }
}
