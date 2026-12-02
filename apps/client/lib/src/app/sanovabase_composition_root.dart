import 'dart:math';

import '../core/network/json_http_transport.dart';
import '../core/security/backend_auth_api.dart';
import '../core/security/backend_session_api.dart';
import '../core/security/device_enrollment.dart';
import '../core/security/device_request_signer.dart';
import '../core/security/secure_secret_store.dart';
import '../core/security/telegram_login_coordinator.dart';
import '../features/auth/application/account_unlink_controller.dart';
import '../features/auth/application/telegram_login_presenter.dart';
import '../features/chat/application/telegram_runtime_controller.dart';
import '../features/chat/application/chat_message_reducer.dart';
import '../features/chat/domain/chat_id.dart';
import '../features/subscription/infrastructure/backend_subscription_api.dart';
import '../features/translation/application/incoming_translation_controller.dart';
import '../features/translation/application/outgoing_translation_controller.dart';
import '../features/translation/application/translation_preferences.dart';
import '../features/translation/infrastructure/backend_translation_api.dart';
import '../features/voice_translation/application/voice_translation_controller.dart';
import '../features/voice_translation/application/voice_translation_ports.dart';
import '../features/voice_translation/infrastructure/backend_voice_translation_api.dart';
import '../telegram/application/telegram_client_port.dart';
import '../telegram/application/telegram_identity_reader.dart';

/// Creates one coherent graph of application services for a process.
///
/// Endpoint, TDLib credentials, and provider implementations are inputs. The
/// root deliberately does not contain provider URLs, API keys, or model names.
final class SanovabaseCompositionRoot {
  SanovabaseCompositionRoot({
    required Uri backendBaseUri,
    required JsonHttpTransport httpTransport,
    required JsonHttpGetTransport httpGetTransport,
    required TelegramClientPort telegramClient,
    required ExternalAuthorizationLauncher authorizationLauncher,
    required Uri redirectUri,
    VoiceTranslationApiPort? voiceTranslationApi,
    SecureStoragePort? secureStorage,
    VoiceRecorderPort? voiceRecorder,
    String defaultTargetLanguage = 'English',
  }) : secrets = SecureSecretStore(secureStorage ?? FlutterSecureStoragePort()),
       telegramClient = telegramClient,
       preferences = TranslationPreferences(
         defaultTargetLanguage: defaultTargetLanguage,
       ) {
    final signer = DeviceRequestSigner(secrets: secrets);
    final auth = BackendAuthApi(
      baseUri: backendBaseUri,
      transport: httpTransport,
      secrets: secrets,
    );
    final backendSession = BackendSessionApi(
      baseUri: backendBaseUri,
      transport: httpTransport,
      requestSigner: signer,
      refreshSigner: signer,
      secrets: secrets,
    );
    final translationApi = BackendTranslationApi(
      baseUri: backendBaseUri,
      transport: httpTransport,
      signer: signer,
    );
    final subscriptions = BackendSubscriptionApi(
      baseUri: backendBaseUri,
      transport: httpGetTransport,
      signer: signer,
    );
    final configuredVoiceApi =
        voiceTranslationApi ??
        (httpTransport is BinaryHttpTransport
            ? BackendVoiceTranslationApi(
                baseUri: backendBaseUri,
                transport: httpTransport as BinaryHttpTransport,
                signer: signer,
              )
            : null);
    if (configuredVoiceApi == null) {
      throw ArgumentError(
        'voiceTranslationApi or a BinaryHttpTransport is required',
      );
    }
    final incoming = IncomingTranslationController(
      preferences: preferences,
      translationApi: translationApi,
      messages: _messageReducer,
      requestKeyFactory: _requestKey,
    );
    runtime = TelegramRuntimeController(
      telegramClient: telegramClient,
      incomingTranslation: incoming,
      messages: _messageReducer,
      preferences: preferences,
      subscriptionLoader: subscriptions.fetchOverview,
    );
    loginPresenter = TelegramLoginPresenter(
      TelegramLoginCoordinator(
        auth: auth,
        enrollmentFactory: DeviceEnrollmentFactory(),
        authorizationLauncher: authorizationLauncher,
        localTelegramIdentity: TelegramClientIdentityReader(telegramClient),
        redirectUri: redirectUri,
      ),
    );
    accountUnlink = AccountUnlinkController(
      backend: backendSession,
      telegram: telegramClient,
      secrets: secrets,
    );
    this.translationApi = translationApi;
    this.voiceTranslationApi = configuredVoiceApi;
    recorder = voiceRecorder;
  }

  final SecureSecretStore secrets;
  final TelegramClientPort telegramClient;
  final TranslationPreferences preferences;
  late final BackendTranslationApi translationApi;
  late final VoiceTranslationApiPort voiceTranslationApi;
  late final VoiceRecorderPort? recorder;
  late final TelegramLoginPresenter loginPresenter;
  late final AccountUnlinkPort accountUnlink;
  late final TelegramRuntimeController runtime;
  final _messageReducer = ChatMessageReducer();

  OutgoingTranslationController outgoingFor(ChatId chatId) =>
      OutgoingTranslationController(
        chatId: chatId,
        preferences: preferences,
        translationApi: translationApi,
        telegramClient: telegramClient,
        requestKeyFactory: _requestKey,
      );

  VoiceTranslationController voiceFor(ChatId chatId) {
    final voiceRecorder = recorder;
    if (voiceRecorder == null) {
      throw StateError('voice recorder is not configured');
    }
    return VoiceTranslationController(
      chatId: chatId,
      recorder: voiceRecorder,
      voiceApi: voiceTranslationApi,
      telegramClient: telegramClient,
      preferences: preferences,
      requestKeyFactory: _requestKey,
    );
  }

  static String _requestKey() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final random = Random.secure().nextInt(1 << 32);
    return 'client-$now-$random';
  }
}
