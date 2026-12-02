final class ClientRuntimeConfiguration {
  const ClientRuntimeConfiguration({
    required this.backendBaseUri,
    required this.redirectUri,
    required this.telegramApiId,
    required this.telegramApiHash,
    required this.environment,
    required this.defaultTargetLanguage,
    required this.applicationVersion,
    this.telegramTestDc = false,
  });

  factory ClientRuntimeConfiguration.fromEnvironment() {
    const backendUrl = String.fromEnvironment(
      'SANOVABASE_BACKEND_URL',
      defaultValue: 'http://127.0.0.1:8000',
    );
    const redirectUrl = String.fromEnvironment(
      'SANOVABASE_REDIRECT_URL',
      defaultValue: 'sanovabase://auth/callback',
    );
    const apiId = int.fromEnvironment('SANOVABASE_TELEGRAM_API_ID');
    const apiHash = String.fromEnvironment('SANOVABASE_TELEGRAM_API_HASH');
    const environment = String.fromEnvironment(
      'SANOVABASE_CLIENT_ENVIRONMENT',
      defaultValue: 'development',
    );
    const targetLanguage = String.fromEnvironment(
      'SANOVABASE_DEFAULT_TARGET_LANGUAGE',
      defaultValue: 'English',
    );
    const applicationVersion = String.fromEnvironment(
      'SANOVABASE_APP_VERSION',
      defaultValue: '1.0.0',
    );
    const testDc = bool.fromEnvironment('SANOVABASE_TELEGRAM_TEST_DC');

    return ClientRuntimeConfiguration(
      backendBaseUri: Uri.parse(backendUrl),
      redirectUri: Uri.parse(redirectUrl),
      telegramApiId: apiId,
      telegramApiHash: apiHash,
      environment: environment,
      defaultTargetLanguage: targetLanguage,
      applicationVersion: applicationVersion,
      telegramTestDc: testDc,
    ).validated();
  }

  final Uri backendBaseUri;
  final Uri redirectUri;
  final int telegramApiId;
  final String telegramApiHash;
  final String environment;
  final String defaultTargetLanguage;
  final String applicationVersion;
  final bool telegramTestDc;

  bool get isProduction => environment == 'production';

  ClientRuntimeConfiguration validated() {
    if (environment != 'development' && environment != 'production') {
      throw const ClientConfigurationException('environment_invalid');
    }
    if (telegramApiId <= 0 || telegramApiHash.trim().isEmpty) {
      throw const ClientConfigurationException('telegram_credentials_missing');
    }
    if (!_isValidBackendUri(backendBaseUri, production: isProduction)) {
      throw const ClientConfigurationException('backend_url_invalid');
    }
    if (redirectUri.scheme != 'sanovabase' ||
        redirectUri.host != 'auth' ||
        redirectUri.path != '/callback' ||
        redirectUri.hasQuery ||
        redirectUri.hasFragment ||
        redirectUri.userInfo.isNotEmpty) {
      throw const ClientConfigurationException('redirect_url_invalid');
    }
    if (defaultTargetLanguage.trim().isEmpty) {
      throw const ClientConfigurationException('target_language_invalid');
    }
    if (applicationVersion.trim().isEmpty) {
      throw const ClientConfigurationException('application_version_invalid');
    }
    return this;
  }

  static bool _isValidBackendUri(Uri value, {required bool production}) {
    if (!value.hasScheme ||
        !value.hasAuthority ||
        value.userInfo.isNotEmpty ||
        value.hasQuery ||
        value.hasFragment) {
      return false;
    }
    if (production) {
      return value.scheme == 'https';
    }
    if (value.scheme == 'https') {
      return true;
    }
    return value.scheme == 'http' &&
        (value.host == '127.0.0.1' || value.host == 'localhost');
  }
}

final class ClientConfigurationException implements Exception {
  const ClientConfigurationException(this.code);

  final String code;

  @override
  String toString() => 'ClientConfigurationException($code)';
}
