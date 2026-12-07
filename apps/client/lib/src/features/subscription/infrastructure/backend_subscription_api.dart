import '../../../core/network/json_http_transport.dart';
import '../../../core/security/authenticated_request_signer.dart';

final class BackendSubscriptionApiError implements Exception {
  const BackendSubscriptionApiError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendSubscriptionApiError($code, $statusCode)';
}

final class QuotaSnapshot {
  const QuotaSnapshot({
    required this.kind,
    required this.limitUnits,
    required this.consumedUnits,
    required this.reservedUnits,
    required this.remainingUnits,
  });

  final String kind;
  final int limitUnits;
  final int consumedUnits;
  final int reservedUnits;
  final int remainingUnits;
}

final class SubscriptionSnapshot {
  const SubscriptionSnapshot({
    required this.planCode,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.queuePosition,
    required this.quotas,
  });

  final String planCode;
  final String status;
  final DateTime startsAt;
  final DateTime endsAt;
  final int? queuePosition;
  final List<QuotaSnapshot> quotas;
}

final class PaidWaitingCapacitySnapshot {
  const PaidWaitingCapacitySnapshot({
    required this.planCode,
    required this.paidAt,
    required this.waitingPosition,
  });

  final String planCode;
  final DateTime paidAt;
  final int waitingPosition;
}

final class TrialDailyRequestSnapshot {
  const TrialDailyRequestSnapshot({
    required this.kind,
    required this.limitRequests,
    required this.usedRequests,
    required this.remainingRequests,
  });

  final String kind;
  final int limitRequests;
  final int usedRequests;
  final int remainingRequests;
}

final class FreeTrialSnapshot {
  const FreeTrialSnapshot({
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.quotas,
    required this.dailyRequests,
  });

  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final List<QuotaSnapshot> quotas;
  final List<TrialDailyRequestSnapshot> dailyRequests;
}

final class SubscriptionOverview {
  const SubscriptionOverview({
    required this.active,
    required this.queued,
    required this.paidWaitingCapacity,
    required this.queueCapacity,
    this.trial,
  });

  final SubscriptionSnapshot? active;
  final List<SubscriptionSnapshot> queued;
  final List<PaidWaitingCapacitySnapshot> paidWaitingCapacity;
  final int queueCapacity;
  final FreeTrialSnapshot? trial;
}

final class BackendSubscriptionApi {
  BackendSubscriptionApi({
    required Uri baseUri,
    required JsonHttpGetTransport transport,
    required AuthenticatedRequestSigner signer,
  }) : this._(
         baseUri: _validatedBaseUri(baseUri),
         transport: transport,
         signer: signer,
       );

  BackendSubscriptionApi._({
    required this._baseUri,
    required this._transport,
    required this._signer,
  });

  final Uri _baseUri;
  final JsonHttpGetTransport _transport;
  final AuthenticatedRequestSigner _signer;

  Future<SubscriptionOverview> fetchOverview() async {
    const target = '/v1/subscription';
    final auth = await _signer.authorize(method: 'GET', target: target);
    final response = await _transport.get(
      uri: _baseUri.resolve(target.substring(1)),
      headers: {
        'Authorization': 'DPoP ${auth.accessToken}',
        'DPoP': auth.proof,
      },
    );
    if (response.statusCode != 200) {
      throw BackendSubscriptionApiError(
        'subscription_request_failed',
        statusCode: response.statusCode,
      );
    }
    try {
      final body = _object(response.body);
      final capacity = body['queue_capacity'];
      final queuedJson = body['queued'];
      final waitingJson = body['paid_waiting_capacity'];
      final trialJson = body['trial'];
      if (capacity != 3 ||
          queuedJson is! List<Object?> ||
          waitingJson is! List<Object?>) {
        throw const FormatException('invalid subscription overview');
      }
      final activeJson = body['active'];
      final active = activeJson == null
          ? null
          : _subscription(_object(activeJson));
      final queued = queuedJson
          .map((item) => _subscription(_object(item)))
          .toList(growable: false);
      final paidWaitingCapacity = waitingJson
          .map((item) => _paidWaitingCapacity(_object(item)))
          .toList(growable: false);
      final trial = trialJson == null ? null : _freeTrial(_object(trialJson));
      if (active != null && active.status != 'active') {
        throw const FormatException('invalid active subscription status');
      }
      for (var index = 0; index < queued.length; index += 1) {
        final item = queued[index];
        if (item.status != 'queued' || item.queuePosition != index + 1) {
          throw const FormatException('invalid subscription queue');
        }
      }
      for (var index = 0; index < paidWaitingCapacity.length; index += 1) {
        if (paidWaitingCapacity[index].waitingPosition != index + 1) {
          throw const FormatException('invalid paid waiting order');
        }
      }
      return SubscriptionOverview(
        active: active,
        queued: queued,
        paidWaitingCapacity: paidWaitingCapacity,
        queueCapacity: capacity as int,
        trial: trial,
      );
    } on BackendSubscriptionApiError {
      rethrow;
    } on Object {
      throw const BackendSubscriptionApiError('invalid_subscription_response');
    }
  }

  static FreeTrialSnapshot _freeTrial(Map<String, Object?> value) {
    final status = value['status'];
    final startsAtValue = value['starts_at'];
    final endsAtValue = value['ends_at'];
    final startsAt = startsAtValue == null
        ? null
        : DateTime.tryParse(startsAtValue as String? ?? '');
    final endsAt = endsAtValue == null
        ? null
        : DateTime.tryParse(endsAtValue as String? ?? '');
    final quotaJson = value['quotas'];
    final dailyJson = value['daily_requests'];
    if (status is! String ||
        !{'eligible', 'active', 'expired', 'exhausted'}.contains(status) ||
        (startsAtValue != null && startsAt == null) ||
        (endsAtValue != null && endsAt == null) ||
        quotaJson is! List<Object?> ||
        dailyJson is! List<Object?>) {
      throw const FormatException('invalid free trial');
    }
    final dailyRequests = dailyJson
        .map((item) {
          final row = _object(item);
          final kind = row['kind'];
          final limit = row['limit_requests'];
          final used = row['used_requests'];
          final remaining = row['remaining_requests'];
          if (kind is! String ||
              limit is! int ||
              used is! int ||
              remaining is! int ||
              limit < 0 ||
              used < 0 ||
              remaining < 0 ||
              used + remaining != limit) {
            throw const FormatException('invalid trial daily requests');
          }
          return TrialDailyRequestSnapshot(
            kind: kind,
            limitRequests: limit,
            usedRequests: used,
            remainingRequests: remaining,
          );
        })
        .toList(growable: false);
    return FreeTrialSnapshot(
      status: status,
      startsAt: startsAt,
      endsAt: endsAt,
      quotas: quotaJson
          .map((item) => _quota(_object(item)))
          .toList(growable: false),
      dailyRequests: dailyRequests,
    );
  }

  static PaidWaitingCapacitySnapshot _paidWaitingCapacity(
    Map<String, Object?> value,
  ) {
    final planCode = value['plan_code'];
    final paidAt = DateTime.tryParse(value['paid_at'] as String? ?? '');
    final waitingPosition = value['waiting_position'];
    if (planCode is! String ||
        planCode.isEmpty ||
        paidAt == null ||
        waitingPosition is! int ||
        waitingPosition < 1) {
      throw const FormatException('invalid paid waiting entitlement');
    }
    return PaidWaitingCapacitySnapshot(
      planCode: planCode,
      paidAt: paidAt,
      waitingPosition: waitingPosition,
    );
  }

  static SubscriptionSnapshot _subscription(Map<String, Object?> value) {
    final planCode = value['plan_code'];
    final status = value['status'];
    final startsAt = DateTime.tryParse(value['starts_at'] as String? ?? '');
    final endsAt = DateTime.tryParse(value['ends_at'] as String? ?? '');
    final queuePosition = value['queue_position'];
    final quotaJson = value['quotas'];
    if (planCode is! String ||
        planCode.isEmpty ||
        status is! String ||
        startsAt == null ||
        endsAt == null ||
        !endsAt.isAfter(startsAt) ||
        (queuePosition != null && queuePosition is! int) ||
        quotaJson is! List<Object?>) {
      throw const FormatException('invalid subscription');
    }
    return SubscriptionSnapshot(
      planCode: planCode,
      status: status,
      startsAt: startsAt,
      endsAt: endsAt,
      queuePosition: queuePosition as int?,
      quotas: quotaJson
          .map((item) => _quota(_object(item)))
          .toList(growable: false),
    );
  }

  static QuotaSnapshot _quota(Map<String, Object?> value) {
    final kind = value['kind'];
    final limit = value['limit_units'];
    final consumed = value['consumed_units'];
    final reserved = value['reserved_units'];
    final remaining = value['remaining_units'];
    if (kind is! String ||
        limit is! int ||
        consumed is! int ||
        reserved is! int ||
        remaining is! int ||
        limit < 0 ||
        consumed < 0 ||
        reserved < 0 ||
        remaining < 0 ||
        consumed + reserved + remaining != limit) {
      throw const FormatException('invalid quota');
    }
    return QuotaSnapshot(
      kind: kind,
      limitUnits: limit,
      consumedUnits: consumed,
      reservedUnits: reserved,
      remainingUnits: remaining,
    );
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
