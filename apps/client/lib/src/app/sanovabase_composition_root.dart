import 'dart:math';

// Public dependency names intentionally initialize private ownership fields.
// ignore_for_file: prefer_initializing_formals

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
import '../features/chat/application/media_auto_download_coordinator.dart';
import '../features/chat/application/media_network_connectivity_port.dart';
import '../features/chat/infrastructure/media_network_connectivity.dart';
import '../features/chat/application/chat_message_reducer.dart';
import '../features/chat/domain/chat_id.dart';
import '../features/payment/infrastructure/backend_payment_api.dart';
import '../features/payment/infrastructure/backend_invoice_issuance_api.dart';
import '../features/payment/infrastructure/backend_payment_options_api.dart';
import '../features/subscription/infrastructure/backend_subscription_api.dart';
import '../features/translation/application/incoming_translation_controller.dart';
import '../features/translation/application/outgoing_translation_controller.dart';
import '../features/translation/application/translation_preferences.dart';
import '../features/translation/infrastructure/backend_translation_api.dart';
import '../features/translation/infrastructure/translation_preferences_repository.dart';
import '../features/voice_translation/application/voice_translation_controller.dart';
import '../features/voice_translation/application/voice_translation_ports.dart';
import '../features/voice_translation/infrastructure/backend_voice_translation_api.dart';
import '../telegram/application/telegram_client_port.dart';
import '../telegram/application/telegram_scheduled_message_port.dart';
import '../telegram/application/telegram_identity_reader.dart';
import '../telegram/application/telegram_message_actions_port.dart';
import '../telegram/application/telegram_media_port.dart';
import '../telegram/application/telegram_voice_note_recorder_port.dart';
import '../telegram/application/telegram_incoming_message_notifier.dart';
import '../telegram/application/telegram_send_reconciliation.dart';
import '../telegram/domain/telegram_models.dart';
import '../telegram/infrastructure/flutter_message_notification_port.dart';
import '../telegram/infrastructure/telegram_calls_coordinator.dart';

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
    SecureSecretStore? secretStore,
    VoiceRecorderPort? voiceRecorder,
    TelegramVoiceNoteRecorderPort? telegramVoiceNoteRecorder,
    String defaultTargetLanguage = 'English',
    TranslationPreferences? preferences,
    TranslationPreferencesRepository? preferencesRepository,
    MessageNotificationPort? notificationPort,
    MediaNetworkConnectivity? mediaNetworkConnectivity,
  }) : secrets =
           secretStore ??
           SecureSecretStore(secureStorage ?? FlutterSecureStoragePort()),
       telegramClient = telegramClient,
       preferences =
           preferences ??
           TranslationPreferences(defaultTargetLanguage: defaultTargetLanguage),
       _authorizationLauncher = authorizationLauncher,
       _preferencesRepository = preferencesRepository,
       telegramVoiceNoteRecorder = telegramVoiceNoteRecorder,
       mediaNetwork =
           mediaNetworkConnectivity ?? ConnectivityPlusMediaNetwork(),
       notifications = TelegramIncomingMessageNotifier(
         updates: telegramClient.updates,
         notifications: notificationPort ?? FlutterMessageNotificationPort(),
       ),
       calls = TelegramCallsCoordinator(client: telegramClient) {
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
    final payments = BackendPaymentApi(
      baseUri: backendBaseUri,
      transport: httpGetTransport,
      signer: signer,
    );
    paymentOptionsApi = BackendPaymentOptionsApi(
      baseUri: backendBaseUri,
      transport: httpGetTransport,
      signer: signer,
    );
    invoiceIssuanceApi = BackendInvoiceIssuanceApi(
      baseUri: backendBaseUri,
      transport: httpTransport,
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
    incomingTranslation = IncomingTranslationController(
      preferences: this.preferences,
      translationApi: translationApi,
      messages: _messageReducer,
      requestKeyFactory: _requestKey,
    );
    runtime = TelegramRuntimeController(
      telegramClient: telegramClient,
      incomingTranslation: incomingTranslation,
      messages: _messageReducer,
      preferences: this.preferences,
      subscriptionLoader: subscriptions.fetchOverview,
      paymentHistoryLoader: payments.fetchHistory,
      backendSessionAvailabilityLoader: secrets.hasBackendSession,
    );
    mediaAutoDownload = telegramClient is TelegramMediaPort
        ? MediaAutoDownloadCoordinator(
            media: telegramClient as TelegramMediaPort,
            preferences: this.preferences,
            network: mediaNetwork,
          )
        : null;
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
  final ExternalAuthorizationLauncher _authorizationLauncher;
  TranslationPreferencesRepository? _preferencesRepository;
  late final BackendTranslationApi translationApi;
  late final BackendPaymentOptionsApi paymentOptionsApi;
  late final BackendInvoiceIssuanceApi invoiceIssuanceApi;
  late final VoiceTranslationApiPort voiceTranslationApi;
  late final VoiceRecorderPort? recorder;
  final TelegramVoiceNoteRecorderPort? telegramVoiceNoteRecorder;
  final MediaNetworkConnectivity mediaNetwork;
  late final MediaAutoDownloadCoordinator? mediaAutoDownload;
  late final TelegramLoginPresenter loginPresenter;
  late final AccountUnlinkPort accountUnlink;
  late final TelegramRuntimeController runtime;
  late final IncomingTranslationController incomingTranslation;
  final TelegramIncomingMessageNotifier notifications;
  final TelegramCallsCoordinator calls;
  Future<void>? _notificationStart;
  final _messageReducer = ChatMessageReducer();

  Future<void> enableNotifications() =>
      _notificationStart ??= notifications.start().catchError((Object _) {
        _notificationStart = null;
      });

  Future<void> close() async {
    await calls.close();
    await notifications.close();
    await mediaAutoDownload?.close();
    await mediaNetwork.close();
  }

  Future<void> startCallsIfAvailable() async {
    if (calls.isAvailable) await calls.start();
  }

  Future<void> clearNotifications() => notifications.clearAll();

  OutgoingTranslationController outgoingFor(ChatId chatId) =>
      OutgoingTranslationController(
        chatId: chatId,
        preferences: preferences,
        translationApi: translationApi,
        telegramClient: telegramClient,
        requestKeyFactory: _requestKey,
      );

  VoiceTranslationController voiceFor(
    ChatId chatId, {
    bool allowVoiceTranslation = true,
  }) {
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
      allowVoiceTranslation: allowVoiceTranslation,
    );
  }

  Future<SafeTelegramSendResult> sendPlainText({
    required ChatId chatId,
    required String text,
    int? messageThreadId,
  }) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be blank');
    }
    return sendTextWithReconciliation(
      telegramClient: telegramClient,
      chatId: chatId,
      text: text,
      idempotencyKey: _requestKey(),
      messageThreadId: messageThreadId,
    );
  }

  Future<SafeTelegramSendResult> sendScheduledText({
    required ChatId chatId,
    required String text,
    required DateTime scheduleAt,
    int? messageThreadId,
  }) async {
    final scheduled = telegramClient;
    if (scheduled is! TelegramScheduledMessagePort) {
      throw StateError('Scheduled message sending is unavailable');
    }
    final idempotencyKey = _requestKey();
    TelegramSendReceipt? receipt;
    try {
      receipt = await (scheduled as TelegramScheduledMessagePort)
          .sendScheduledText(
            chatId: chatId,
            text: text,
            idempotencyKey: idempotencyKey,
            scheduleAt: scheduleAt,
            messageThreadId: messageThreadId,
          );
    } on TelegramSendOutcomeUnknown {
      // The TDLib request may have succeeded even when its confirmation timed
      // out; resolve it through the same idempotency key before returning.
    } on TelegramSendRejected {
      // Resolve a rejected request through the authoritative local attempt.
    }
    if (receipt == null) {
      return reconcileTextSend(
        telegramClient: telegramClient,
        chatId: chatId,
        idempotencyKey: idempotencyKey,
      );
    }
    if (receipt.chatId != chatId ||
        receipt.idempotencyKey != idempotencyKey ||
        receipt.messageId <= 0) {
      throw StateError('TDLib returned an invalid scheduled message receipt');
    }
    return SafeTelegramSendResult.sent(receipt);
  }

  Future<SafeTelegramSendResult> sendWhenOnlineText({
    required ChatId chatId,
    required String text,
    int? messageThreadId,
  }) async {
    final scheduled = telegramClient;
    if (scheduled is! TelegramScheduledMessagePort) {
      throw StateError('Send-when-online is unavailable');
    }
    final idempotencyKey = _requestKey();
    TelegramSendReceipt? receipt;
    try {
      receipt = await (scheduled as TelegramScheduledMessagePort)
          .sendWhenOnlineText(
            chatId: chatId,
            text: text,
            idempotencyKey: idempotencyKey,
            messageThreadId: messageThreadId,
          );
    } on TelegramSendOutcomeUnknown {
      // Resolve uncertain TDLib confirmation through the same key.
    } on TelegramSendRejected {
      // Resolve the authoritative local attempt before returning.
    }
    if (receipt == null) {
      return reconcileTextSend(
        telegramClient: telegramClient,
        chatId: chatId,
        idempotencyKey: idempotencyKey,
      );
    }
    if (receipt.chatId != chatId ||
        receipt.idempotencyKey != idempotencyKey ||
        receipt.messageId <= 0) {
      throw StateError('TDLib returned an invalid online-send receipt');
    }
    return SafeTelegramSendResult.sent(receipt);
  }

  Future<SafeTelegramSendResult> sendSilentlyText({
    required ChatId chatId,
    required String text,
    int? messageThreadId,
  }) async {
    final scheduled = telegramClient;
    if (scheduled is! TelegramScheduledMessagePort) {
      throw StateError('Silent message sending is unavailable');
    }
    final idempotencyKey = _requestKey();
    TelegramSendReceipt? receipt;
    try {
      receipt = await (scheduled as TelegramScheduledMessagePort)
          .sendSilentlyText(
            chatId: chatId,
            text: text,
            idempotencyKey: idempotencyKey,
            messageThreadId: messageThreadId,
          );
    } on TelegramSendOutcomeUnknown {
      // Resolve uncertain TDLib confirmation through the same key.
    } on TelegramSendRejected {
      // Resolve the authoritative local attempt before returning.
    }
    if (receipt == null) {
      return reconcileTextSend(
        telegramClient: telegramClient,
        chatId: chatId,
        idempotencyKey: idempotencyKey,
      );
    }
    if (receipt.chatId != chatId ||
        receipt.idempotencyKey != idempotencyKey ||
        receipt.messageId <= 0) {
      throw StateError('TDLib returned an invalid silent-send receipt');
    }
    return SafeTelegramSendResult.sent(receipt);
  }

  TelegramMessageActionsPort? get messageActions =>
      telegramClient is TelegramMessageActionsPort
      ? telegramClient as TelegramMessageActionsPort
      : null;

  Future<SafeTelegramSendResult> sendMedia({
    required ChatId chatId,
    required TelegramOutgoingMedia media,
    int? messageThreadId,
  }) async {
    final telegramMedia = telegramClient;
    if (telegramMedia is! TelegramMediaPort) {
      throw StateError('Telegram media sending is unavailable');
    }
    final idempotencyKey = _requestKey();
    try {
      final receipt = await (telegramMedia as TelegramMediaPort).sendMedia(
        chatId: chatId,
        media: media,
        idempotencyKey: idempotencyKey,
        messageThreadId: messageThreadId,
      );
      if (receipt.chatId == chatId &&
          receipt.idempotencyKey == idempotencyKey &&
          receipt.messageId > 0) {
        return SafeTelegramSendResult.sent(receipt);
      }
    } on TelegramSendOutcomeUnknown {
      // Reconcile by the same key; never repeat an uncertain media send.
    } on TelegramSendRejected {
      // A rejected send is checked through the same authoritative lookup.
    }
    return reconcileTextSend(
      telegramClient: telegramClient,
      chatId: chatId,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<List<int>> sendMediaAlbum({
    required ChatId chatId,
    required List<TelegramOutgoingMedia> media,
    int? messageThreadId,
  }) async {
    final telegramMedia = telegramClient;
    if (telegramMedia is! TelegramMediaPort) {
      throw StateError('Telegram media sending is unavailable');
    }
    if (media.length < 2 || media.length > 10) {
      throw ArgumentError.value(
        media.length,
        'media',
        'must contain 2-10 files',
      );
    }
    return (telegramMedia as TelegramMediaPort).sendMediaAlbum(
      chatId: chatId,
      media: List<TelegramOutgoingMedia>.unmodifiable(media),
      messageThreadId: messageThreadId,
    );
  }

  Future<SafeTelegramSendResult> replyText({
    required ChatId chatId,
    required int replyToMessageId,
    required String text,
    int? messageThreadId,
  }) async {
    final actions = messageActions;
    if (actions == null) {
      throw StateError('Telegram message actions are not available');
    }
    final normalized = text.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be blank');
    }
    final idempotencyKey = _requestKey();
    try {
      final receipt = await actions.replyText(
        chatId: chatId,
        replyToMessageId: replyToMessageId,
        text: text,
        idempotencyKey: idempotencyKey,
        messageThreadId: messageThreadId,
      );
      if (receipt.chatId == chatId &&
          receipt.idempotencyKey == idempotencyKey &&
          receipt.messageId > 0) {
        return SafeTelegramSendResult.sent(receipt);
      }
    } on TelegramSendOutcomeUnknown {
      // Reconcile the exact sending ID; never resend an uncertain reply.
    } on TelegramSendRejected {
      // TDLib rejected the attempt; expose only the reconciled outcome.
    }
    return reconcileTextSend(
      telegramClient: telegramClient,
      chatId: chatId,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<void> persistPreferences() async {
    final repository = _preferencesRepository;
    if (repository != null) {
      await repository.save(preferences);
    }
  }

  Future<void> namespacePreferencesForAccount(String accountKey) async {
    final repository = _preferencesRepository;
    if (repository == null || repository.accountKey == accountKey) {
      return;
    }
    _preferencesRepository = await repository.migrateLegacyToAccount(
      accountKey,
      preferences,
    );
  }

  Future<bool> openSupportTelegram() =>
      _authorizationLauncher.open(Uri.parse('https://t.me/Sanjidewe'));

  Future<bool> openSupportEmail() =>
      _authorizationLauncher.open(Uri.parse('mailto:founder@sanovabase.com'));

  Future<PaymentOptions> loadPaymentOptions() => paymentOptionsApi.fetch();

  Future<PaymentInvoiceSnapshot> issuePaymentInvoice(
    PaymentPlanOption plan,
    PaymentRouteOption route,
  ) => invoiceIssuanceApi.issue(
    requestKey: _requestKey(),
    planCode: plan.code,
    network: route.network,
    asset: route.asset,
  );

  static String _requestKey() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final random = Random.secure().nextInt(1 << 32);
    return 'client-$now-$random';
  }
}
