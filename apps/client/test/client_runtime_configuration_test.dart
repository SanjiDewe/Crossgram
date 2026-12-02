import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/app/client_runtime_configuration.dart';

void main() {
  ClientRuntimeConfiguration subject({
    Uri? backend,
    String environment = 'development',
    int apiId = 1,
    String apiHash = 'hash',
  }) => ClientRuntimeConfiguration(
    backendBaseUri: backend ?? Uri.parse('http://127.0.0.1:8000'),
    redirectUri: Uri.parse('sanovabase://auth/callback'),
    telegramApiId: apiId,
    telegramApiHash: apiHash,
    environment: environment,
    defaultTargetLanguage: 'English',
    applicationVersion: '1.0.0',
  );

  test('accepts loopback HTTP only in development', () {
    expect(subject().validated(), isNotNull);
    expect(
      () => subject(backend: Uri.parse('http://api.example.com')).validated(),
      throwsA(
        isA<ClientConfigurationException>().having(
          (error) => error.code,
          'code',
          'backend_url_invalid',
        ),
      ),
    );
  });

  test('requires HTTPS backend in production', () {
    expect(
      subject(
        backend: Uri.parse('https://api.example.com'),
        environment: 'production',
      ).validated(),
      isNotNull,
    );
    expect(
      () => subject(environment: 'production').validated(),
      throwsA(isA<ClientConfigurationException>()),
    );
  });

  test('fails closed when Telegram credentials are absent', () {
    expect(
      () => subject(apiId: 0, apiHash: '').validated(),
      throwsA(
        isA<ClientConfigurationException>().having(
          (error) => error.code,
          'code',
          'telegram_credentials_missing',
        ),
      ),
    );
  });
}
