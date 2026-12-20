import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/features/voice_translation/application/voice_translation_controller.dart';
import 'package:sanovabase_client/src/features/voice_translation/application/voice_translation_ports.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class FakeVoiceRecorder implements VoiceRecorderPort {
  int starts = 0;
  int stops = 0;
  int cancellations = 0;
  CapturedVoiceAudio capture = CapturedVoiceAudio(
    bytes: [1, 2, 3],
    format: 'test-audio',
    durationMilliseconds: 1250,
  );

  @override
  Future<void> cancel() async => cancellations++;

  @override
  Future<void> start() async => starts++;

  @override
  Future<CapturedVoiceAudio> stop() async {
    stops++;
    return capture;
  }
}

final class FakeVoiceApi implements VoiceTranslationApiPort {
  String transcript = 'hello from voice';
  String translatedText = 'halo dari suara';
  int processedDurationMilliseconds = 1250;
  final calls =
      <
        ({String key, ChatId chatId, CapturedVoiceAudio audio, String target})
      >[];
  final cancelled = <String>[];
  Completer<VoiceTranslationResult>? pending;

  @override
  Future<void> cancel({required String requestKey}) async {
    cancelled.add(requestKey);
  }

  @override
  Future<VoiceTranslationResult> process({
    required String requestKey,
    required ChatId chatId,
    required CapturedVoiceAudio audio,
    required String targetLanguage,
  }) {
    calls.add((
      key: requestKey,
      chatId: chatId,
      audio: audio,
      target: targetLanguage,
    ));
    final completer = pending;
    if (completer != null) {
      return completer.future;
    }
    return Future.value(
      VoiceTranslationResult(
        requestKey: requestKey,
        transcript: transcript,
        translatedText: translatedText,
        processedDurationMilliseconds: processedDurationMilliseconds,
      ),
    );
  }
}

final class VoiceTelegramClient implements TelegramClientPort {
  final sent = <({ChatId chatId, String text, String key})>[];
  final reconciled = <({ChatId chatId, String key})>[];
  Object? sendError;
  TelegramSendReconciliation reconciliation =
      const TelegramSendReconciliation.unknown();

  @override
  Stream<TelegramUpdate> get updates => const Stream.empty();

  @override
  Future<void> close() async {}

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async =>
      const LocalTelegramDeletionResult(
        databaseDeleted: true,
        encryptionKeyDeleted: true,
        cacheDeleted: true,
      );

  @override
  Future<TelegramAccount> getMe() async =>
      const TelegramAccount(userId: 1, displayName: 'Voice Test');

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async =>
      const [];

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) async {
    reconciled.add((chatId: chatId, key: idempotencyKey));
    return reconciliation;
  }

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) async {
    sent.add((chatId: chatId, text: text, key: idempotencyKey));
    if (sendError case final error?) throw error;
    return TelegramSendReceipt(
      chatId: chatId,
      messageId: sent.length,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {}
}

VoiceTranslationController controller({
  required FakeVoiceRecorder recorder,
  required FakeVoiceApi api,
  required VoiceTelegramClient telegram,
  required TranslationPreferences preferences,
  ChatId chatId = const ChatId(1),
  bool allowVoiceTranslation = true,
}) {
  var sequence = 0;
  return VoiceTranslationController(
    chatId: chatId,
    recorder: recorder,
    voiceApi: api,
    telegramClient: telegram,
    preferences: preferences,
    requestKeyFactory: () => 'voice-${++sequence}',
    allowVoiceTranslation: allowVoiceTranslation,
  );
}

void main() {
  test('secret-chat controller rejects voice translation before recording or backend calls', () async {
    final recorder = FakeVoiceRecorder();
    final api = FakeVoiceApi();
    final subject = controller(
      recorder: recorder,
      api: api,
      telegram: VoiceTelegramClient(),
      preferences: TranslationPreferences(defaultTargetLanguage: 'English'),
      allowVoiceTranslation: false,
    );

    await expectLater(subject.pressMic(), throwsStateError);
    await expectLater(subject.releaseMic(), throwsStateError);

    expect(recorder.starts, 0);
    expect(recorder.stops, 0);
    expect(api.calls, isEmpty);
    expect(subject.state.phase, VoiceTranslationPhase.idle);
  });

  test(
    'release processes audio but sends only edited translated text',
    () async {
      final recorder = FakeVoiceRecorder();
      final api = FakeVoiceApi();
      final telegram = VoiceTelegramClient();
      final subject = controller(
        recorder: recorder,
        api: api,
        telegram: telegram,
        preferences: TranslationPreferences(
          defaultTargetLanguage: 'Indonesian',
        ),
      );

      await subject.pressMic();
      await subject.releaseMic();

      expect(recorder.starts, 1);
      expect(recorder.stops, 1);
      expect(telegram.sent, isEmpty);
      expect(subject.state.phase, VoiceTranslationPhase.preview);
      expect(subject.state.transcript, 'hello from voice');
      expect(subject.state.translatedText, 'halo dari suara');
      expect(api.calls.single.target, 'Indonesian');

      subject.editTranslation('hasil edit final');
      await subject.sendTranslation();

      expect(telegram.sent, hasLength(1));
      expect(telegram.sent.single.text, 'hasil edit final');
      expect(telegram.sent.single.text, isNot(subject.state.transcript));
      expect(telegram.sent.single.key, 'voice-1');
      expect(subject.state.phase, VoiceTranslationPhase.sent);
      await expectLater(subject.sendTranslation(), throwsStateError);
      expect(telegram.sent, hasLength(1));
    },
  );

  test('empty STT or translation result blocks every Telegram send', () async {
    for (final result in [
      (transcript: ' ', translation: 'translated'),
      (transcript: 'source', translation: ' '),
    ]) {
      final recorder = FakeVoiceRecorder();
      final api = FakeVoiceApi()
        ..transcript = result.transcript
        ..translatedText = result.translation;
      final telegram = VoiceTelegramClient();
      final subject = controller(
        recorder: recorder,
        api: api,
        telegram: telegram,
        preferences: TranslationPreferences(defaultTargetLanguage: 'English'),
      );

      await subject.pressMic();
      await subject.releaseMic();

      expect(subject.state.phase, VoiceTranslationPhase.failed);
      expect(telegram.sent, isEmpty);
      await expectLater(subject.sendTranslation(), throwsStateError);
    }
  });

  test(
    'cancel recording discards audio without invoking AI or Telegram',
    () async {
      final recorder = FakeVoiceRecorder();
      final api = FakeVoiceApi();
      final telegram = VoiceTelegramClient();
      final subject = controller(
        recorder: recorder,
        api: api,
        telegram: telegram,
        preferences: TranslationPreferences(defaultTargetLanguage: 'English'),
      );

      await subject.pressMic();
      await subject.cancel();

      expect(recorder.cancellations, 1);
      expect(api.calls, isEmpty);
      expect(telegram.sent, isEmpty);
      expect(subject.state.phase, VoiceTranslationPhase.cancelled);
    },
  );

  test(
    'cancel processing suppresses a late transcript and translation',
    () async {
      final recorder = FakeVoiceRecorder();
      final completer = Completer<VoiceTranslationResult>();
      final api = FakeVoiceApi()..pending = completer;
      final telegram = VoiceTelegramClient();
      final subject = controller(
        recorder: recorder,
        api: api,
        telegram: telegram,
        preferences: TranslationPreferences(defaultTargetLanguage: 'English'),
      );

      await subject.pressMic();
      final processing = subject.releaseMic();
      await Future<void>.delayed(Duration.zero);
      await subject.cancel();
      completer.complete(
        const VoiceTranslationResult(
          requestKey: 'voice-1',
          transcript: 'late transcript',
          translatedText: 'late translation',
          processedDurationMilliseconds: 1250,
        ),
      );
      await processing;

      expect(api.cancelled, ['voice-1']);
      expect(subject.state.phase, VoiceTranslationPhase.cancelled);
      expect(subject.state.transcript, isNull);
      expect(subject.state.translatedText, isNull);
      expect(telegram.sent, isEmpty);
    },
  );

  test('voice state and target language remain isolated per chat', () async {
    final preferences = TranslationPreferences(defaultTargetLanguage: 'English')
      ..setChatTargetLanguage(const ChatId(2), 'Japanese');
    final api = FakeVoiceApi();
    final first = controller(
      recorder: FakeVoiceRecorder(),
      api: api,
      telegram: VoiceTelegramClient(),
      preferences: preferences,
    );
    final second = controller(
      recorder: FakeVoiceRecorder(),
      api: api,
      telegram: VoiceTelegramClient(),
      preferences: preferences,
      chatId: const ChatId(2),
    );

    await first.pressMic();
    await first.releaseMic();
    await second.pressMic();
    await second.releaseMic();

    expect(api.calls.map((call) => call.target), ['English', 'Japanese']);
    first.editTranslation('first edit');
    expect(first.state.translatedText, 'first edit');
    expect(second.state.translatedText, 'halo dari suara');
  });

  test(
    'captured audio enforces non-empty data and approved duration limit',
    () {
      expect(
        () => CapturedVoiceAudio(
          bytes: const [],
          format: 'test',
          durationMilliseconds: 1000,
        ),
        throwsArgumentError,
      );
      expect(
        () => CapturedVoiceAudio(
          bytes: const [1],
          format: 'test',
          durationMilliseconds: 180001,
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'voice send remains blocked while Telegram outcome is unknown',
    () async {
      final telegram = VoiceTelegramClient()
        ..sendError = const TelegramSendOutcomeUnknown();
      final subject = controller(
        recorder: FakeVoiceRecorder(),
        api: FakeVoiceApi(),
        telegram: telegram,
        preferences: TranslationPreferences(
          defaultTargetLanguage: 'Indonesian',
        ),
      );

      await subject.pressMic();
      await subject.releaseMic();
      await subject.sendTranslation();

      expect(subject.state.phase, VoiceTranslationPhase.sendUncertain);
      expect(subject.state.errorCode, 'telegram_send_outcome_unknown');
      await expectLater(subject.sendTranslation(), throwsStateError);
      await expectLater(subject.pressMic(), throwsStateError);
      expect(telegram.sent, hasLength(1));

      telegram.reconciliation = const TelegramSendReconciliation.sent(
        TelegramSendReceipt(
          chatId: ChatId(1),
          messageId: 9100,
          idempotencyKey: 'voice-1',
        ),
      );
      await subject.reconcileSend();

      expect(subject.state.phase, VoiceTranslationPhase.sent);
      expect(telegram.sent, hasLength(1));
    },
  );
}
