import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/app/sanovabase_composition_root.dart';
import 'package:sanovabase_client/src/core/network/json_http_transport.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/core/security/telegram_login_coordinator.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/voice_translation/application/voice_translation_ports.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_message_actions_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_send_reconciliation.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class _MemorySecrets implements SecureStoragePort {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

final class _FakeHttp implements JsonHttpTransport, JsonHttpGetTransport {
  @override
  Future<JsonHttpResponse> get({
    required Uri uri,
    required Map<String, String> headers,
  }) async => const JsonHttpResponse(statusCode: 401, body: null);

  @override
  Future<JsonHttpResponse> post({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async => const JsonHttpResponse(statusCode: 500, body: null);
}

final class _FakeLauncher implements ExternalAuthorizationLauncher {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri authorizationUrl) async {
    opened.add(authorizationUrl);
    return true;
  }
}

final class _FakeVoiceApi implements VoiceTranslationApiPort {
  @override
  Future<void> cancel({required String requestKey}) async {}

  @override
  Future<VoiceTranslationResult> process({
    required String requestKey,
    required ChatId chatId,
    required CapturedVoiceAudio audio,
    required String targetLanguage,
  }) async => VoiceTranslationResult(
    requestKey: requestKey,
    transcript: 'transcript',
    translatedText: 'translation',
    processedDurationMilliseconds: audio.durationMilliseconds,
  );
}

final class _FakeRecorder implements VoiceRecorderPort {
  @override
  Future<void> cancel() async {}

  @override
  Future<CapturedVoiceAudio> stop() async => CapturedVoiceAudio(
    bytes: const [1],
    format: 'wav',
    durationMilliseconds: 1,
  );

  @override
  Future<void> start() async {}
}

final class _FakeTelegram
    implements TelegramClientPort, TelegramMessageActionsPort {
  final controller = StreamController<TelegramUpdate>.broadcast();
  bool started = false;
  bool closed = false;
  int? repliedTo;

  @override
  Stream<TelegramUpdate> get updates => controller.stream;

  @override
  Future<void> close() async {
    closed = true;
    await controller.close();
  }

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async =>
      const LocalTelegramDeletionResult(
        databaseDeleted: true,
        encryptionKeyDeleted: true,
        cacheDeleted: true,
      );

  @override
  Future<TelegramAccount> getMe() async =>
      const TelegramAccount(userId: 7, displayName: 'Test User');

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async =>
      const [
        TelegramChatSummary(
          chatId: ChatId(9),
          title: 'Private chat',
          lastActivityUnixMilliseconds: 1,
        ),
      ];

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
  Future<TelegramSendReceipt> replyText({
    required ChatId chatId,
    required int replyToMessageId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) async {
    repliedTo = replyToMessageId;
    return TelegramSendReceipt(
      chatId: chatId,
      messageId: 2,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> editText({
    required ChatId chatId,
    required int messageId,
    required String text,
  }) async {}

  @override
  Future<void> editCaption({
    required ChatId chatId,
    required int messageId,
    required String caption,
  }) async {}

  @override
  Future<void> deleteMessage({
    required ChatId chatId,
    required int messageId,
    required bool revoke,
  }) async {}

  @override
  Future<void> setMessagePinned({
    required ChatId chatId,
    required int messageId,
    required bool pinned,
  }) async {}

  @override
  Future<TelegramForwardReceipt> forwardMessage({
    required ChatId fromChatId,
    required int messageId,
    required ChatId toChatId,
  }) async => TelegramForwardReceipt(
    fromChatId: fromChatId,
    sourceMessageId: messageId,
    toChatId: toChatId,
    forwardedMessageId: 3,
  );

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {
    started = true;
  }
}

void main() {
  test('composition root wires shared runtime, auth storage, and feature factories', () async {
    final telegram = _FakeTelegram();
    final launcher = _FakeLauncher();
    final root = SanovabaseCompositionRoot(
      backendBaseUri: Uri.parse('http://127.0.0.1:8000'),
      httpTransport: _FakeHttp(),
      httpGetTransport: _FakeHttp(),
      telegramClient: telegram,
      authorizationLauncher: launcher,
      redirectUri: Uri.parse('sanovabase://auth/callback'),
      voiceTranslationApi: _FakeVoiceApi(),
      voiceRecorder: _FakeRecorder(),
      secureStorage: _MemorySecrets(),
    );

    expect(root.loginPresenter, isNotNull);
    expect(root.accountUnlink, isNotNull);
    expect(root.outgoingFor(const ChatId(9)), isNotNull);
    expect(root.voiceFor(const ChatId(9)), isNotNull);
    expect(root.messageActions, same(telegram));
    final reply = await root.replyText(
      chatId: const ChatId(9),
      replyToMessageId: 11,
      text: 'reply',
    );
    expect(reply.status, SafeTelegramSendStatus.sent);
    expect(telegram.repliedTo, 11);
    expect(await root.openSupportTelegram(), isTrue);
    expect(await root.openSupportEmail(), isTrue);
    expect(launcher.opened, [
      Uri.parse('https://t.me/Sanjidewe'),
      Uri.parse('mailto:founder@sanovabase.com'),
    ]);
    root.preferences.setChatTargetLanguage(const ChatId(9), 'Indonesian');
    expect(
      root.preferences.settingsFor(const ChatId(9)).targetLanguage,
      'Indonesian',
    );

    await root.runtime.start(_configuration());
    expect(telegram.started, isTrue);
    telegram.controller.add(
      const TelegramConnectionUpdate(TelegramConnectionState.ready),
    );
    await Future<void>.delayed(Duration.zero);
    telegram.controller.add(
      const TelegramMessageUpdate(
        chatId: ChatId(9),
        messageId: 11,
        text: 'hello',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.live,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final state = root.runtime.presentationState;
    expect(state.connectionState, TelegramConnectionState.ready);
    expect(state.account?.userId, 7);
    expect(state.threads.single.messages.single.originalText, 'hello');
    await root.runtime.close();
    expect(telegram.closed, isTrue);
  });
}

TelegramClientConfiguration _configuration() =>
    const TelegramClientConfiguration(
      apiId: 1,
      apiHash: 'test',
      databaseDirectory: 'database',
      filesDirectory: 'files',
      databaseEncryptionKey: [1],
      systemLanguageCode: 'id',
      deviceModel: 'test',
      systemVersion: 'test',
      applicationVersion: '1',
    );
