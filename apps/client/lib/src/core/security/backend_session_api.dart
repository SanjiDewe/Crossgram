import '../network/json_http_transport.dart';
import 'authenticated_request_signer.dart';
import 'secure_secret_store.dart';
import 'telegram_auth_port.dart';

final class BackendSessionApiError implements Exception {
  const BackendSessionApiError(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() => 'BackendSessionApiError($code, $statusCode)';
}

abstract interface class BackendDeviceRevocationPort {
  Future<void> revokeForUnlink();
}

final class BackendSessionApi implements BackendDeviceRevocationPort {
  BackendSessionApi({
    required Uri baseUri,
    required this._transport,
    required this._requestSigner,
    required this._refreshSigner,
    required this._secrets,
  }) : _baseUri = _validatedBaseUri(baseUri);

  final Uri _baseUri;
  final JsonHttpTransport _transport;
  final AuthenticatedRequestSigner _requestSigner;
  final AuthenticatedRefreshSigner _refreshSigner;
  final SecureSecretStore _secrets;

  Future<DeviceSessionTokens> refresh() async {
    final authorization = await _refreshSigner.authorizeRefresh();
    final response = await _transport.post(
      uri: _resolve('/v1/auth/refresh'),
      headers: const {},
      body: {
        'refresh_token': authorization.refreshToken,
        'proof': authorization.proof,
      },
    );
    if (response.statusCode != 200) {
      if (response.statusCode == 401) {
        await _clearLocalSessionOrThrow();
      }
      throw BackendSessionApiError(
        'session_refresh_failed',
        statusCode: response.statusCode,
      );
    }
    final tokens = _tokenResponse(response.body);
    await _secrets.replaceAppSessionTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return tokens;
  }

  Future<void> logout() async {
    const target = '/v1/auth/logout';
    final authorization = await _requestSigner.authorize(
      method: 'POST',
      target: target,
    );
    final response = await _transport.post(
      uri: _resolve(target),
      headers: {'Authorization': 'DPoP ${authorization.accessToken}'},
      body: {'proof': authorization.proof},
    );
    if (response.statusCode != 204 && response.statusCode != 401) {
      throw BackendSessionApiError(
        'session_logout_failed',
        statusCode: response.statusCode,
      );
    }
    await _clearLocalSessionOrThrow();
  }

  /// Revokes the bound backend device without deleting local TDLib state.
  ///
  /// Local destructive cleanup is orchestrated separately so a backend failure
  /// cannot strand an active remote session after local credentials are erased.
  @override
  Future<void> revokeForUnlink() async {
    const target = '/v1/auth/unlink';
    final authorization = await _requestSigner.authorize(
      method: 'POST',
      target: target,
    );
    final response = await _transport.post(
      uri: _resolve(target),
      headers: {'Authorization': 'DPoP ${authorization.accessToken}'},
      body: {'proof': authorization.proof},
    );
    if (response.statusCode != 204 && response.statusCode != 401) {
      throw BackendSessionApiError(
        'session_unlink_failed',
        statusCode: response.statusCode,
      );
    }
  }

  Future<void> _clearLocalSessionOrThrow() async {
    final result = await _secrets.clearAppSession();
    if (!result.isComplete) {
      throw const BackendSessionApiError('local_session_cleanup_failed');
    }
  }

  DeviceSessionTokens _tokenResponse(Object? value) {
    if (value is! Map<String, Object?>) {
      throw const BackendSessionApiError('invalid_token_response');
    }
    final accessToken = value['access_token'];
    final refreshToken = value['refresh_token'];
    final accessExpiresAt = _dateTime(value['access_expires_at']);
    final refreshExpiresAt = _dateTime(value['refresh_expires_at']);
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        accessExpiresAt == null ||
        refreshExpiresAt == null ||
        value['token_type'] != 'DPoP' ||
        !refreshExpiresAt.isAfter(accessExpiresAt)) {
      throw const BackendSessionApiError('invalid_token_response');
    }
    return DeviceSessionTokens(
      accessToken: accessToken,
      accessExpiresAt: accessExpiresAt,
      refreshToken: refreshToken,
      refreshExpiresAt: refreshExpiresAt,
    );
  }

  Uri _resolve(String target) => _baseUri.resolve(target.substring(1));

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
