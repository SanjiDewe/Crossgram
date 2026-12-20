// Public dependency names intentionally initialize private ownership fields.
// ignore_for_file: prefer_initializing_formals

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/network/json_http_transport.dart';
import '../core/security/secure_secret_store.dart';
import '../core/security/telegram_deep_link_listener.dart';
import '../core/security/url_launcher_authorization_launcher.dart';
import '../features/auth/application/telegram_authorization_controller.dart';
import '../features/chat/infrastructure/transient_telegram_voice_note_recorder.dart';
import '../features/voice_translation/infrastructure/transient_wav_voice_recorder.dart';
import '../features/translation/infrastructure/translation_preferences_repository.dart';
import '../telegram/application/telegram_authorization_port.dart';
import '../telegram/application/telegram_client_port.dart';
import '../telegram/application/telegram_voice_note_recorder_port.dart';
import '../telegram/infrastructure/local_telegram_session_destroyer.dart';
import '../telegram/infrastructure/td_json_telegram_client.dart';
import '../telegram/infrastructure/tdlib_encryption_key_manager.dart';
import 'client_runtime_configuration.dart';
import 'application_language_controller.dart';
import 'sanovabase_composition_root.dart';
import 'telegram_account_storage_layout.dart';
import 'telegram_account_registry.dart';
import '../telegram/domain/telegram_account_profile.dart';

typedef ApplicationSupportDirectoryLoader = Future<Directory> Function();
typedef TelegramRuntimeFactory =
    ({TelegramClientPort client, TelegramAuthorizationPort authorization})
    Function(SecureSecretStore secrets);

final class SanovabaseRuntimeBootstrap {
  SanovabaseRuntimeBootstrap({
    ClientRuntimeConfiguration? configuration,
    ApplicationSupportDirectoryLoader? supportDirectoryLoader,
    SecureStoragePort? secureStorage,
    TelegramRuntimeFactory? telegramFactory,
    TransientWavVoiceRecorder? voiceRecorder,
    TelegramVoiceNoteRecorderPort? telegramVoiceNoteRecorder,
    this.startupTimeout = const Duration(seconds: 30),
  }) : _configuration = configuration,
       _supportDirectoryLoader =
           supportDirectoryLoader ?? getApplicationSupportDirectory,
       _secureStorage = secureStorage,
       _telegramFactory = telegramFactory,
       _voiceRecorder = voiceRecorder,
       _telegramVoiceNoteRecorder = telegramVoiceNoteRecorder;

  final ClientRuntimeConfiguration? _configuration;
  final ApplicationSupportDirectoryLoader _supportDirectoryLoader;
  final SecureStoragePort? _secureStorage;
  final TelegramRuntimeFactory? _telegramFactory;
  final TransientWavVoiceRecorder? _voiceRecorder;
  final TelegramVoiceNoteRecorderPort? _telegramVoiceNoteRecorder;
  final Duration startupTimeout;

  SecureStoragePort get secureStorage =>
      _secureStorage ?? FlutterSecureStoragePort();

  Future<TelegramAccountRegistrySnapshot> loadAccountRegistry() =>
      TelegramAccountRegistry(secureStorage).load();

  Future<TelegramAccountRegistrySnapshot> registerAccount(
    TelegramAccountProfile account, {
    bool makeActive = true,
  }) =>
      TelegramAccountRegistry(secureStorage)
          .upsert(account, makeActive: makeActive);

  Future<TelegramAccountRegistrySnapshot> activateAccount(String accountKey) =>
      TelegramAccountRegistry(secureStorage).setActive(accountKey);

  Future<SanovabaseRuntimeSession> start({String? accountKey}) async {
    final configuration =
        (_configuration ?? ClientRuntimeConfiguration.fromEnvironment())
            .validated();
    final supportDirectory = await _withStartupTimeout(
      _supportDirectoryLoader(),
      'support_directory',
    );
    final tdlibDirectory = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}tdlib',
    );
    final layout = TelegramAccountStorageLayout(tdlibDirectory);
    final databaseDirectory = accountKey == null
        ? layout.legacyDatabase
        : layout.database(accountKey);
    final filesDirectory = accountKey == null
        ? layout.legacyFiles
        : layout.files(accountKey);
    await tdlibDirectory.create(recursive: true);
    await databaseDirectory.create(recursive: true);
    await filesDirectory.create(recursive: true);

    final storage = _secureStorage ?? FlutterSecureStoragePort();
    final applicationLanguage = ApplicationLanguageController(storage);
    await _withStartupTimeout(applicationLanguage.load(), 'language');
    final secrets = SecureSecretStore(storage);
    final tdlibSecrets = accountKey == null
        ? secrets
        : SecureSecretStore(
            storage,
            namespace: 'crossgram.account.$accountKey',
          );
    final preferencesRepository = TranslationPreferencesRepository(
      storage,
      accountKey: accountKey,
    );
    final preferences = await _withStartupTimeout(
      preferencesRepository.load(
        defaultTargetLanguage: configuration.defaultTargetLanguage,
      ),
      'preferences',
    );
    final keyManager = TdlibEncryptionKeyManager(tdlibSecrets);
    final keyLockFile = accountKey == null
        ? File(
            '${tdlibDirectory.path}${Platform.pathSeparator}encryption-key.lock',
          )
        : layout.encryptionLock(accountKey);
    late final List<int> encryptionKey;
    try {
      encryptionKey = await _withStartupTimeout(
        keyManager.loadOrCreate(
          existingDatabaseDirectory: databaseDirectory,
          creationLockFile: keyLockFile,
        ),
        'tdlib_encryption_key',
      );
    } on TdlibEncryptionKeyException catch (error) {
      final locale = applicationLanguage.locale;
      applicationLanguage.dispose();
      throw SanovabaseRuntimeBootstrapFailure(
        code: 'tdlib_key_${error.code}',
        locale: locale,
      );
    }
    final telegram =
        _telegramFactory?.call(secrets) ??
        _createNativeTelegramRuntime(tdlibSecrets);
    final transport = IoJsonHttpTransport();
    final recorder = _voiceRecorder ?? TransientWavVoiceRecorder();
    final telegramVoiceNoteRecorder =
        _telegramVoiceNoteRecorder ?? TransientTelegramVoiceNoteRecorder();

    try {
      final composition = SanovabaseCompositionRoot(
        backendBaseUri: configuration.backendBaseUri,
        httpTransport: transport,
        httpGetTransport: transport,
        telegramClient: telegram.client,
        authorizationLauncher: const UrlLauncherAuthorizationLauncher(),
        redirectUri: configuration.redirectUri,
        secureStorage: storage,
        secretStore: accountKey == null ? null : tdlibSecrets,
        voiceRecorder: recorder,
        telegramVoiceNoteRecorder: telegramVoiceNoteRecorder,
        defaultTargetLanguage: configuration.defaultTargetLanguage,
        preferences: preferences,
        preferencesRepository: preferencesRepository,
      );
      final authorization = TelegramAuthorizationController(
        telegram.authorization,
      );
      final deepLinks = TelegramDeepLinkListener(
        redirectUri: configuration.redirectUri,
        onCallback: composition.loginPresenter.handleCallback,
      );
      final tdlibConfiguration = TelegramClientConfiguration(
        apiId: configuration.telegramApiId,
        apiHash: configuration.telegramApiHash,
        databaseDirectory: databaseDirectory.path,
        filesDirectory: filesDirectory.path,
        databaseEncryptionKey: encryptionKey,
        systemLanguageCode: _systemLanguageCode(),
        deviceModel: Platform.localHostname,
        systemVersion: Platform.operatingSystemVersion,
        applicationVersion: configuration.applicationVersion,
        useTestDc: configuration.telegramTestDc,
      );
      await _withStartupTimeout(
        composition.runtime.start(tdlibConfiguration),
        'telegram_runtime',
        locale: applicationLanguage.locale,
      );
      await _withStartupTimeout(
        composition.startCallsIfAvailable(),
        'telegram_calls',
        locale: applicationLanguage.locale,
      );
      return SanovabaseRuntimeSession(
        composition: composition,
        authorization: authorization,
        applicationLanguage: applicationLanguage,
        deepLinks: deepLinks,
        transport: transport,
        recorder: recorder,
        telegramVoiceNoteRecorder: telegramVoiceNoteRecorder,
        accountKey: accountKey,
      );
    } on Object {
      transport.close();
      await recorder.dispose();
      await telegramVoiceNoteRecorder.dispose();
      await telegram.client.close();
      rethrow;
    }
  }

  Future<T> _withStartupTimeout<T>(
    Future<T> operation,
    String phase, {
    Locale locale = const Locale('en'),
  }) => operation.timeout(
    startupTimeout,
    onTimeout: () {
      debugPrint(
        '[Crossgram startup] timeout phase=$phase '
        'after=${startupTimeout.inSeconds}s',
      );
      throw SanovabaseRuntimeBootstrapFailure(
        code: 'startup_timeout_$phase',
        locale: locale,
      );
    },
  );

  /// Resets the local Telegram copy after the user confirms the action.
  /// Backend credentials and account history are intentionally left intact.
  Future<void> resetLocalTelegramSession({String? accountKey}) async {
    final supportDirectory = await _supportDirectoryLoader();
    final tdlibDirectory = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}tdlib',
    );
    final layout = TelegramAccountStorageLayout(tdlibDirectory);
    final storage = _secureStorage ?? FlutterSecureStoragePort();
    final secrets = accountKey == null
        ? SecureSecretStore(storage)
        : SecureSecretStore(
            storage,
            namespace: 'crossgram.account.$accountKey',
          );
    await TdlibEncryptionKeyManager(secrets).resetLocalData(
      databaseDirectory: accountKey == null
          ? layout.legacyDatabase
          : layout.database(accountKey),
      filesDirectory: accountKey == null
          ? layout.legacyFiles
          : layout.files(accountKey),
      creationLockFile: accountKey == null
          ? File(
              '${tdlibDirectory.path}${Platform.pathSeparator}encryption-key.lock',
            )
          : layout.encryptionLock(accountKey),
    );
  }

  static ({TelegramClientPort client, TelegramAuthorizationPort authorization})
  _createNativeTelegramRuntime(SecretStorePort secrets) {
    final client = TdJsonTelegramClient.native(
      sessionDestroyer: FilesystemLocalTelegramSessionDestroyer(secrets),
    );
    return (client: client, authorization: client);
  }

  static String _systemLanguageCode() {
    final locale = Platform.localeName.split(RegExp('[-_]')).first.trim();
    return locale.isEmpty ? 'en' : locale;
  }
}

final class SanovabaseRuntimeBootstrapFailure implements Exception {
  const SanovabaseRuntimeBootstrapFailure({
    required this.code,
    required this.locale,
  });

  final String code;
  final Locale locale;
}

final class SanovabaseRuntimeSession {
  SanovabaseRuntimeSession({
    required this.composition,
    required this.authorization,
    required this.applicationLanguage,
    required this.deepLinks,
    required IoJsonHttpTransport transport,
    required TransientWavVoiceRecorder recorder,
    required TelegramVoiceNoteRecorderPort telegramVoiceNoteRecorder,
    this.accountKey,
  }) : _transport = transport,
       _recorder = recorder,
       _telegramVoiceNoteRecorder = telegramVoiceNoteRecorder;

  final SanovabaseCompositionRoot composition;
  final TelegramAuthorizationController authorization;
  final ApplicationLanguageController applicationLanguage;
  final TelegramDeepLinkListener deepLinks;
  final IoJsonHttpTransport _transport;
  final TransientWavVoiceRecorder _recorder;
  final TelegramVoiceNoteRecorderPort _telegramVoiceNoteRecorder;
  final String? accountKey;
  bool _closed = false;

  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    await deepLinks.stop();
    authorization.dispose();
    applicationLanguage.dispose();
    await composition.close();
    await composition.runtime.close();
    await _recorder.dispose();
    await _telegramVoiceNoteRecorder.dispose();
    _transport.close();
  }
}
