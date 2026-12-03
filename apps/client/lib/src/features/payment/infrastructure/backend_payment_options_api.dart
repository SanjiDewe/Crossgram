import '../../../core/network/json_http_transport.dart';
import '../../../core/security/authenticated_request_signer.dart';

final class PaymentPlanOption {
  const PaymentPlanOption({
    required this.code,
    required this.durationSeconds,
    required this.textCharacterQuota,
    required this.sttSecondsQuota,
  });

  final String code;
  final int durationSeconds;
  final int textCharacterQuota;
  final int sttSecondsQuota;
}

final class PaymentRouteOption {
  const PaymentRouteOption({
    required this.network,
    required this.asset,
    required this.tokenContract,
  });

  final String network;
  final String asset;
  final String? tokenContract;

  String get identity => '$network\u0000$asset\u0000${tokenContract ?? ''}';
}

final class PaymentOptions {
  const PaymentOptions({required this.plans, required this.routes});

  final List<PaymentPlanOption> plans;
  final List<PaymentRouteOption> routes;
}

final class BackendPaymentOptionsError implements Exception {
  const BackendPaymentOptionsError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;
}

final class BackendPaymentOptionsApi {
  factory BackendPaymentOptionsApi({
    required Uri baseUri,
    required JsonHttpGetTransport transport,
    required AuthenticatedRequestSigner signer,
  }) =>
      BackendPaymentOptionsApi._(_validatedBaseUri(baseUri), transport, signer);

  const BackendPaymentOptionsApi._(
    this._baseUri,
    this._transport,
    this._signer,
  );

  final Uri _baseUri;
  final JsonHttpGetTransport _transport;
  final AuthenticatedRequestSigner _signer;

  Future<PaymentOptions> fetch() async {
    const target = '/v1/payments/options';
    final auth = await _signer.authorize(method: 'GET', target: target);
    final response = await _transport.get(
      uri: _baseUri.resolve(target.substring(1)),
      headers: {
        'Authorization': 'DPoP ${auth.accessToken}',
        'DPoP': auth.proof,
      },
    );
    if (response.statusCode != 200) {
      throw BackendPaymentOptionsError(
        response.statusCode == 503
            ? 'payment_options_unavailable'
            : 'payment_options_request_failed',
        statusCode: response.statusCode,
      );
    }
    try {
      final body = _object(response.body);
      final rawPlans = body['plans'];
      final rawRoutes = body['routes'];
      if (rawPlans is! List<Object?> ||
          rawPlans.isEmpty ||
          rawPlans.length > 20 ||
          rawRoutes is! List<Object?> ||
          rawRoutes.length > 100) {
        throw const FormatException('invalid payment options');
      }
      final plans = rawPlans
          .map((value) {
            final item = _object(value);
            final code = item['code'];
            final duration = item['duration_seconds'];
            final textQuota = item['text_character_quota'];
            final sttQuota = item['stt_seconds_quota'];
            if (code is! String ||
                code.trim().isEmpty ||
                duration is! int ||
                duration <= 0 ||
                textQuota is! int ||
                textQuota <= 0 ||
                sttQuota is! int ||
                sttQuota <= 0) {
              throw const FormatException('invalid plan option');
            }
            return PaymentPlanOption(
              code: code,
              durationSeconds: duration,
              textCharacterQuota: textQuota,
              sttSecondsQuota: sttQuota,
            );
          })
          .toList(growable: false);
      if (plans.map((plan) => plan.code).toSet().length != plans.length) {
        throw const FormatException('duplicate plan option');
      }
      final routes = rawRoutes
          .map((value) {
            final item = _object(value);
            final network = item['network'];
            final asset = item['asset'];
            final tokenContract = item['token_contract'];
            if (network is! String ||
                network.trim().isEmpty ||
                asset is! String ||
                asset.trim().isEmpty ||
                (tokenContract != null &&
                    (tokenContract is! String ||
                        tokenContract.trim().isEmpty))) {
              throw const FormatException('invalid payment route');
            }
            return PaymentRouteOption(
              network: network,
              asset: asset,
              tokenContract: tokenContract as String?,
            );
          })
          .toList(growable: false);
      if (routes.map((route) => route.identity).toSet().length !=
          routes.length) {
        throw const FormatException('duplicate payment route');
      }
      return PaymentOptions(plans: plans, routes: routes);
    } on Object {
      throw const BackendPaymentOptionsError(
        'invalid_payment_options_response',
      );
    }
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
