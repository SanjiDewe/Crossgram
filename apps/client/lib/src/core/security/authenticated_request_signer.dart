final class AuthenticatedRequest {
  const AuthenticatedRequest({required this.accessToken, required this.proof});

  final String accessToken;
  final String proof;
}

final class AuthenticatedRefreshRequest {
  const AuthenticatedRefreshRequest({
    required this.refreshToken,
    required this.proof,
  });

  final String refreshToken;
  final String proof;
}

/// Supplies a fresh device-bound proof for one exact HTTP method and target.
///
/// Implementations read the access credential and device key from secure local
/// storage. Neither value belongs in product configuration or source code.
abstract interface class AuthenticatedRequestSigner {
  Future<AuthenticatedRequest> authorize({
    required String method,
    required String target,
  });
}

abstract interface class AuthenticatedRefreshSigner {
  Future<AuthenticatedRefreshRequest> authorizeRefresh();
}
