import '../network/json_http_transport.dart';
import 'device_enrollment.dart';
import 'secure_secret_store.dart';
import 'telegram_auth_port.dart';

export 'telegram_auth_port.dart'
    show
        DeviceChallengeContract,
        DeviceSessionTokens,
        TelegramLoginAttemptContract;

final class BackendAuthApiError implements Exception {
  const BackendAuthApiError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendAuthApiError($code, $statusCode)';
}

final class BackendAuthApi implements TelegramAuthPort {
  BackendAuthApi({
    required Uri baseUri,
    required this._transport,
    required this._secrets,
  }) : _baseUri = _validatedBaseUri(baseUri);

  final Uri _baseUri;
  final JsonHttpTransport _transport;
  final SecureSecretStore _secrets;

  @override
  Future<TelegramLoginAttemptContract> startTelegramLogin({
    required String redirectUri,
    required String codeChallenge,
  }) async {
    if (redirectUri.isEmpty || codeChallenge.length != 43) {
      throw ArgumentError('invalid Telegram login attempt input');
    }
    final response = await _transport.post(
      uri: _resolve('/v1/auth/telegram/attempts'),
      headers: const {},
      body: {'redirect_uri': redirectUri, 'code_challenge': codeChallenge},
    );
    if (response.statusCode != 200) {
      throw BackendAuthApiError(
        'telegram_login_attempt_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _objectBody(response.body);
    final authorizationUrl = body['authorization_url'];
    final state = body['state'];
    final expiresAt = _dateTime(body['expires_at']);
    final parsedAuthorizationUrl = authorizationUrl is String
        ? Uri.tryParse(authorizationUrl)
        : null;
    if (parsedAuthorizationUrl == null ||
        parsedAuthorizationUrl.scheme != 'https' ||
        !parsedAuthorizationUrl.hasAuthority ||
        state is! String ||
        state.isEmpty ||
        expiresAt == null) {
      throw const BackendAuthApiError('invalid_login_attempt_response');
    }
    return TelegramLoginAttemptContract(
      authorizationUrl: parsedAuthorizationUrl,
      state: state,
      expiresAt: expiresAt,
    );
  }

  @override
  Future<DeviceChallengeContract> exchangeTelegramCode({
    required String state,
    required String code,
    required String codeVerifier,
    required String redirectUri,
    required PendingDeviceEnrollment enrollment,
  }) async {
    if (state.isEmpty ||
        code.isEmpty ||
        codeVerifier.length < 43 ||
        codeVerifier.length > 128 ||
        redirectUri.isEmpty) {
      throw ArgumentError('invalid Telegram exchange input');
    }
    final response = await _transport.post(
      uri: _resolve('/v1/auth/telegram/exchange'),
      headers: const {},
      body: {
        'state': state,
        'code': code,
        'code_verifier': codeVerifier,
        'redirect_uri': redirectUri,
        'device_public_key': enrollment.encodedPublicKey,
      },
    );
    if (response.statusCode != 200) {
      throw BackendAuthApiError(
        'telegram_exchange_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _objectBody(response.body);
    final challengeId = body['challenge_id'];
    final nonce = body['nonce'];
    final expiresAt = _dateTime(body['expires_at']);
    final telegramUserId = body['telegram_user_id'];
    if (challengeId is! String ||
        nonce is! String ||
        expiresAt == null ||
        telegramUserId is! int ||
        telegramUserId <= 0) {
      throw const BackendAuthApiError('invalid_device_challenge');
    }
    // Validate both values before carrying the challenge into completion.
    await enrollment.signChallenge(
      challengeId: challengeId,
      encodedNonce: nonce,
    );
    return DeviceChallengeContract(
      challengeId: challengeId,
      nonce: nonce,
      expiresAt: expiresAt,
      telegramUserId: telegramUserId,
    );
  }

  @override
  Future<DeviceSessionTokens> completeDeviceEnrollment({
    required PendingDeviceEnrollment enrollment,
    required DeviceChallengeContract challenge,
  }) async {
    final signature = await enrollment.signChallenge(
      challengeId: challenge.challengeId,
      encodedNonce: challenge.nonce,
    );
    final response = await _transport.post(
      uri: _resolve('/v1/auth/device/complete'),
      headers: const {},
      body: {
        'challenge_id': challenge.challengeId,
        'nonce': challenge.nonce,
        'signature': signature,
      },
    );
    if (response.statusCode != 200) {
      throw BackendAuthApiError(
        'device_enrollment_failed',
        statusCode: response.statusCode,
      );
    }
    final body = _objectBody(response.body);
    final accessToken = body['access_token'];
    final refreshToken = body['refresh_token'];
    final accessExpiresAt = _dateTime(body['access_expires_at']);
    final refreshExpiresAt = _dateTime(body['refresh_expires_at']);
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        accessExpiresAt == null ||
        refreshExpiresAt == null ||
        body['token_type'] != 'DPoP' ||
        !refreshExpiresAt.isAfter(accessExpiresAt)) {
      throw const BackendAuthApiError('invalid_token_response');
    }
    await enrollment.persistSession(
      secrets: _secrets,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    return DeviceSessionTokens(
      accessToken: accessToken,
      accessExpiresAt: accessExpiresAt,
      refreshToken: refreshToken,
      refreshExpiresAt: refreshExpiresAt,
    );
  }

  Uri _resolve(String target) => _baseUri.resolve(target.substring(1));

  static Map<String, Object?> _objectBody(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const BackendAuthApiError('invalid_json_response');
    }
    return value;
  }

  static DateTime? _dateTime(Object? value) {
    if (value is! String) {
      return null;
    }
    return DateTime.tryParse(value)?.toUtc();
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
        'must be an HTTPS origin or an HTTP loopback development origin',
      );
    }
    return value.replace(path: '/');
  }
}
