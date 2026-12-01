import '../../../core/network/json_http_transport.dart';
import '../../../core/security/authenticated_request_signer.dart';
import 'backend_payment_api.dart';

final class BackendInvoiceIssuanceError implements Exception {
  const BackendInvoiceIssuanceError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendInvoiceIssuanceError($code, $statusCode)';
}

final class BackendInvoiceIssuanceApi {
  factory BackendInvoiceIssuanceApi({
    required Uri baseUri,
    required JsonHttpTransport transport,
    required AuthenticatedRequestSigner signer,
  }) => BackendInvoiceIssuanceApi._(
    _validatedBaseUri(baseUri),
    transport,
    signer,
  );

  const BackendInvoiceIssuanceApi._(
    this._baseUri,
    this._transport,
    this._signer,
  );

  final Uri _baseUri;
  final JsonHttpTransport _transport;
  final AuthenticatedRequestSigner _signer;

  Future<PaymentInvoiceSnapshot> issue({
    required String requestKey,
    required String planCode,
    required String network,
    required String asset,
  }) async {
    for (final entry in {
      'requestKey': requestKey,
      'planCode': planCode,
      'network': network,
      'asset': asset,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        throw ArgumentError.value(entry.value, entry.key, 'must not be blank');
      }
    }
    const target = '/v1/payments/invoices';
    final auth = await _signer.authorize(method: 'POST', target: target);
    final response = await _transport.post(
      uri: _baseUri.resolve(target.substring(1)),
      headers: {'Authorization': 'DPoP ${auth.accessToken}'},
      body: {
        'request_key': requestKey,
        'plan_code': planCode,
        'network': network,
        'asset': asset,
        'proof': auth.proof,
      },
    );
    if (response.statusCode != 201) {
      throw BackendInvoiceIssuanceError(
        response.statusCode == 409
            ? 'invoice_issuance_conflict'
            : 'invoice_issuance_failed',
        statusCode: response.statusCode,
      );
    }
    try {
      if (response.body is! Map<String, Object?>) {
        throw const FormatException('expected invoice object');
      }
      return BackendPaymentApi.decodeInvoice(
        response.body! as Map<String, Object?>,
      );
    } on Object {
      throw const BackendInvoiceIssuanceError(
        'invalid_invoice_issuance_response',
      );
    }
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
