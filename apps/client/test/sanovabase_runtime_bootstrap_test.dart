import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/app/client_runtime_configuration.dart';
import 'package:sanovabase_client/src/app/sanovabase_runtime_bootstrap.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/voice_translation/infrastructure/transient_wav_voice_recorder.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_authorization_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_voice_note_recorder_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class _MemoryStorage implements SecureStoragePort {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

final class _FakeTelegram
    implements TelegramClientPort, TelegramAuthorizationPort {
  final updatesController = StreamController<TelegramUpdate>.broadcast();
  final authorizationController =
      StreamController<TelegramAuthorizationState>.broadcast();
  TelegramClientConfiguration? configuration;
  bool closed = false;
  int destroyCalls = 0;

  @override
  TelegramAuthorizationState get authorizationState =>
      const TelegramAuthorizationReady();

  @override
  Stream<TelegramAuthorizationState> get authorizationStates =>
      authorizationController.stream;

  @override
  Stream<TelegramUpdate> get updates => updatesController.stream;

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {
    this.configuration = configuration;
  }

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await updatesController.close();
    await authorizationController.close();
  }

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async {
    destroyCalls++;
    return const LocalTelegramDeletionResult(
      databaseDeleted: true,
      encryptionKeyDeleted: true,
      cacheDeleted: true,
    );
  }

  @override
  Future<TelegramAccount> getMe() async =>
      const TelegramAccount(userId: 1, displayName: 'Test');

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async =>
      const [];

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) async => const TelegramSendReconciliation.unknown();

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) async => TelegramSendReceipt(
    chatId: chatId,
    messageId: 1,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<void> registerUser({
    required String firstName,
    required String lastName,
  }) async {}

  @override
  Future<void> requestQrCodeAuthentication() async {}

  @override
  Future<void> cancelQrCodeAuthentication() async {}

  @override
  Future<void> submitAuthenticationCode(String code) async {}

  @override
  Future<void> submitEmailAddress(String emailAddress) async {}

  @override
  Future<void> submitEmailCode(String code) async {}

  @override
  Future<void> submitPassword(String password) async {}

  @override
  Future<void> submitPhoneNumber(String phoneNumber) async {}
}

final class _FakeCaptureDriver implements PcmCaptureDriver {
  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<PcmCaptureSession> start() async => PcmCaptureSession(
    bytes: const Stream<Uint8List>.empty(),
    sampleRateHz: () => 16000,
    channelCount: () => 1,
  );

  @override
  Future<void> stop() async {}

  @override
  Future<bool> supportsPcm16() async => true;
}

final class _FakeVoiceNoteRecorder implements TelegramVoiceNoteRecorderPort {
  @override
  Future<void> cancel() async {}

  @override
  Future<void> discard(String path) async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> start() async {}

  @override
  Future<TelegramVoiceNoteRecording> stop() async =>
      const TelegramVoiceNoteRecording(path: 'voice.m4a', durationSeconds: 1);
}

void main() {
  test(
    'composes and starts the concrete runtime graph from validated inputs',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'sanovabase-bootstrap-',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });
      final telegram = _FakeTelegram();
      final storage = _MemoryStorage();
      final bootstrap = SanovabaseRuntimeBootstrap(
        configuration: ClientRuntimeConfiguration(
          backendBaseUri: Uri.parse('http://127.0.0.1:8000'),
          redirectUri: Uri.parse('sanovabase://auth/callback'),
          telegramApiId: 1,
          telegramApiHash: 'hash',
          environment: 'development',
          defaultTargetLanguage: 'Indonesian',
          applicationVersion: '1.0.0',
        ),
        supportDirectoryLoader: () async => directory,
        secureStorage: storage,
        telegramFactory: (_) => (client: telegram, authorization: telegram),
        voiceRecorder: TransientWavVoiceRecorder(driver: _FakeCaptureDriver()),
        telegramVoiceNoteRecorder: _FakeVoiceNoteRecorder(),
      );

      final session = await bootstrap.start();
      final configuration = telegram.configuration;

      expect(configuration, isNotNull);
      expect(configuration!.databaseEncryptionKey, hasLength(32));
      expect(await Directory(configuration.databaseDirectory).exists(), isTrue);
      expect(await Directory(configuration.filesDirectory).exists(), isTrue);
      expect(
        session.composition.preferences.defaultTargetLanguage,
        'Indonesian',
      );

      await session.close();
      expect(telegram.closed, isTrue);
    },
  );

  test('restart reuses the TDLib database path and close preserves local data', () async {
    final directory = await Directory.systemTemp.createTemp(
      'sanovabase-tdlib-restart-',
    );
    addTearDown(() async {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });
    final clients = <_FakeTelegram>[];
    final storage = _MemoryStorage();
    final bootstrap = SanovabaseRuntimeBootstrap(
      configuration: ClientRuntimeConfiguration(
        backendBaseUri: Uri.parse('http://127.0.0.1:8000'),
        redirectUri: Uri.parse('sanovabase://auth/callback'),
        telegramApiId: 1,
        telegramApiHash: 'hash',
        environment: 'development',
        defaultTargetLanguage: 'English',
        applicationVersion: '1.0.0',
      ),
      supportDirectoryLoader: () async => directory,
      secureStorage: storage,
      telegramFactory: (_) {
        final client = _FakeTelegram();
        clients.add(client);
        return (client: client, authorization: client);
      },
      voiceRecorder: TransientWavVoiceRecorder(driver: _FakeCaptureDriver()),
      telegramVoiceNoteRecorder: _FakeVoiceNoteRecorder(),
    );

    final firstSession = await bootstrap.start();
    final firstConfiguration = clients.first.configuration!;
    final marker = File(
      '${firstConfiguration.databaseDirectory}${Platform.pathSeparator}tdlib-state.marker',
    );
    await marker.writeAsString('persisted by TDLib');
    await firstSession.close();

    expect(await marker.exists(), isTrue);
    expect(clients.first.destroyCalls, 0);

    final secondSession = await bootstrap.start();
    final secondConfiguration = clients.last.configuration!;
    expect(
      secondConfiguration.databaseDirectory,
      firstConfiguration.databaseDirectory,
    );
    expect(
      secondConfiguration.filesDirectory,
      firstConfiguration.filesDirectory,
    );
    expect(await marker.exists(), isTrue);
    expect(clients.last.destroyCalls, 0);
    await secondSession.close();
  });
}
