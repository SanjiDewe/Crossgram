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

  Future<SanovabaseRuntimeSession> start() async {
    final configuration =
        (_configuration ?? ClientRuntimeConfiguration.fromEnvironment())
            .validated();
    final supportDirectory = await _supportDirectoryLoader();
    final tdlibDirectory = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}tdlib',
    );
    final databaseDirectory = Directory(
      '${tdlibDirectory.path}${Platform.pathSeparator}database',
    );
    final filesDirectory = Directory(
      '${tdlibDirectory.path}${Platform.pathSeparator}files',
    );
    await tdlibDirectory.create(recursive: true);
    await databaseDirectory.create(recursive: true);
    await filesDirectory.create(recursive: true);

    final storage = _secureStorage ?? FlutterSecureStoragePort();
    final applicationLanguage = ApplicationLanguageController(storage);
    await applicationLanguage.load();
    final secrets = SecureSecretStore(storage);
    final preferencesRepository = TranslationPreferencesRepository(storage);
    final preferences = await preferencesRepository.load(
      defaultTargetLanguage: configuration.defaultTargetLanguage,
    );
    final keyManager = TdlibEncryptionKeyManager(secrets);
    final keyLockFile = File(
      '${tdlibDirectory.path}${Platform.pathSeparator}encryption-key.lock',
    );
    late final List<int> encryptionKey;
    try {
      encryptionKey = await keyManager.loadOrCreate(
        existingDatabaseDirectory: databaseDirectory,
        creationLockFile: keyLockFile,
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
        _createNativeTelegramRuntime(secrets);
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
      await composition.runtime.start(tdlibConfiguration);
      await composition.startCallsIfAvailable();
      return SanovabaseRuntimeSession(
        composition: composition,
        authorization: authorization,
        applicationLanguage: applicationLanguage,
        deepLinks: deepLinks,
        transport: transport,
        recorder: recorder,
        telegramVoiceNoteRecorder: telegramVoiceNoteRecorder,
      );
    } on Object {
      transport.close();
      await recorder.dispose();
      await telegramVoiceNoteRecorder.dispose();
      await telegram.client.close();
      rethrow;
    }
  }

  /// Resets the local Telegram copy after the user confirms the action.
  /// Backend credentials and account history are intentionally left intact.
  Future<void> resetLocalTelegramSession() async {
    final supportDirectory = await _supportDirectoryLoader();
    final tdlibDirectory = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}tdlib',
    );
    await TdlibEncryptionKeyManager(
      SecureSecretStore(_secureStorage ?? FlutterSecureStoragePort()),
    ).resetLocalData(
      databaseDirectory: Directory(
        '${tdlibDirectory.path}${Platform.pathSeparator}database',
      ),
      filesDirectory: Directory(
        '${tdlibDirectory.path}${Platform.pathSeparator}files',
      ),
      creationLockFile: File(
        '${tdlibDirectory.path}${Platform.pathSeparator}encryption-key.lock',
      ),
    );
  }

  static ({TelegramClientPort client, TelegramAuthorizationPort authorization})
  _createNativeTelegramRuntime(SecureSecretStore secrets) {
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
