// The private fields intentionally receive public dependency names at the
// boundary so callers cannot access controller internals.
// ignore_for_file: prefer_initializing_formals

import '../../chat/domain/chat_id.dart';
import '../../translation/application/translation_preferences.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/application/telegram_send_reconciliation.dart';
import 'voice_translation_ports.dart';

enum VoiceTranslationPhase {
  idle,
  recording,
  processing,
  preview,
  sending,
  reconciling,
  sendUncertain,
  sent,
  cancelled,
  failed,
}

final class VoiceTranslationState {
  const VoiceTranslationState({
    required this.phase,
    this.requestKey,
    this.transcript,
    this.translatedText,
    this.errorCode,
  });

  const VoiceTranslationState.idle() : this(phase: VoiceTranslationPhase.idle);

  final VoiceTranslationPhase phase;
  final String? requestKey;
  final String? transcript;
  final String? translatedText;
  final String? errorCode;
}

final class VoiceTranslationController {
  VoiceTranslationController({
    required this.chatId,
    required VoiceRecorderPort recorder,
    required VoiceTranslationApiPort voiceApi,
    required TelegramClientPort telegramClient,
    required TranslationPreferences preferences,
    required String Function() requestKeyFactory,
    this.allowVoiceTranslation = true,
  }) : _recorder = recorder,
       _voiceApi = voiceApi,
       _telegramClient = telegramClient,
       _preferences = preferences,
       _requestKeyFactory = requestKeyFactory;

  final ChatId chatId;
  final VoiceRecorderPort _recorder;
  final VoiceTranslationApiPort _voiceApi;
  final TelegramClientPort _telegramClient;
  final TranslationPreferences _preferences;
  final String Function() _requestKeyFactory;
  final bool allowVoiceTranslation;

  VoiceTranslationState _state = const VoiceTranslationState.idle();
  int _operationVersion = 0;

  VoiceTranslationState get state => _state;

  Future<void> pressMic() async {
    _ensureVoiceTranslationAvailable();
    if (_state.phase == VoiceTranslationPhase.recording ||
        _state.phase == VoiceTranslationPhase.processing ||
        _state.phase == VoiceTranslationPhase.sending ||
        _state.phase == VoiceTranslationPhase.reconciling ||
        _state.phase == VoiceTranslationPhase.sendUncertain) {
      throw StateError('voice translation operation is already active');
    }
    _operationVersion++;
    _state = const VoiceTranslationState(
      phase: VoiceTranslationPhase.recording,
    );
    try {
      await _recorder.start();
    } on Object catch (error) {
      _state = VoiceTranslationState(
        phase: VoiceTranslationPhase.failed,
        errorCode: error.runtimeType.toString(),
      );
    }
  }

  Future<void> releaseMic() async {
    _ensureVoiceTranslationAvailable();
    if (_state.phase != VoiceTranslationPhase.recording) {
      throw StateError('voice recording is not active');
    }
    final requestKey = _requestKeyFactory();
    final operationVersion = _operationVersion;
    _state = VoiceTranslationState(
      phase: VoiceTranslationPhase.processing,
      requestKey: requestKey,
    );
    try {
      final audio = await _recorder.stop();
      final result = await _voiceApi.process(
        requestKey: requestKey,
        chatId: chatId,
        audio: audio,
        targetLanguage: _preferences.settingsFor(chatId).targetLanguage,
      );
      if (operationVersion != _operationVersion) {
        return;
      }
      if (result.requestKey != requestKey ||
          result.transcript.trim().isEmpty ||
          result.translatedText.trim().isEmpty ||
          result.processedDurationMilliseconds < 0 ||
          result.processedDurationMilliseconds > audio.durationMilliseconds) {
        throw StateError('invalid voice translation response');
      }
      _state = VoiceTranslationState(
        phase: VoiceTranslationPhase.preview,
        requestKey: requestKey,
        transcript: result.transcript,
        translatedText: result.translatedText,
      );
    } on Object catch (error) {
      if (operationVersion != _operationVersion) {
        return;
      }
      _state = VoiceTranslationState(
        phase: VoiceTranslationPhase.failed,
        requestKey: requestKey,
        errorCode: error.runtimeType.toString(),
      );
    }
  }

  void editTranslation(String value) {
    _ensureVoiceTranslationAvailable();
    if (_state.phase != VoiceTranslationPhase.preview) {
      throw StateError('voice translation is not awaiting preview');
    }
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'must not be blank');
    }
    _state = VoiceTranslationState(
      phase: VoiceTranslationPhase.preview,
      requestKey: _state.requestKey,
      transcript: _state.transcript,
      translatedText: value,
    );
  }

  Future<void> sendTranslation() async {
    _ensureVoiceTranslationAvailable();
    final translatedText = _state.translatedText;
    final requestKey = _state.requestKey;
    if (_state.phase != VoiceTranslationPhase.preview ||
        translatedText == null ||
        translatedText.trim().isEmpty ||
        requestKey == null) {
      throw StateError('no voice translation preview is ready');
    }
    final transcript = _state.transcript;
    _state = VoiceTranslationState(
      phase: VoiceTranslationPhase.sending,
      requestKey: requestKey,
      transcript: transcript,
      translatedText: translatedText,
    );
    try {
      final result = await sendTextWithReconciliation(
        telegramClient: _telegramClient,
        chatId: chatId,
        text: translatedText,
        idempotencyKey: requestKey,
      );
      _applySendResult(
        result,
        requestKey: requestKey,
        transcript: transcript,
        translatedText: translatedText,
      );
    } on Object catch (error) {
      _state = VoiceTranslationState(
        phase: VoiceTranslationPhase.failed,
        requestKey: requestKey,
        transcript: transcript,
        translatedText: translatedText,
        errorCode: error.runtimeType.toString(),
      );
    }
  }

  Future<void> reconcileSend() async {
    _ensureVoiceTranslationAvailable();
    if (_state.phase != VoiceTranslationPhase.sendUncertain ||
        _state.requestKey == null ||
        _state.translatedText == null) {
      throw StateError('no uncertain Telegram send requires reconciliation');
    }
    final requestKey = _state.requestKey!;
    final transcript = _state.transcript;
    final translatedText = _state.translatedText!;
    _state = VoiceTranslationState(
      phase: VoiceTranslationPhase.reconciling,
      requestKey: requestKey,
      transcript: transcript,
      translatedText: translatedText,
    );
    final result = await reconcileTextSend(
      telegramClient: _telegramClient,
      chatId: chatId,
      idempotencyKey: requestKey,
    );
    _applySendResult(
      result,
      requestKey: requestKey,
      transcript: transcript,
      translatedText: translatedText,
    );
  }

  void _applySendResult(
    SafeTelegramSendResult result, {
    required String requestKey,
    required String? transcript,
    required String translatedText,
  }) {
    switch (result.status) {
      case SafeTelegramSendStatus.sent:
        _state = VoiceTranslationState(
          phase: VoiceTranslationPhase.sent,
          requestKey: requestKey,
          transcript: transcript,
          translatedText: translatedText,
        );
        return;
      case SafeTelegramSendStatus.confirmedNotSent:
        _state = VoiceTranslationState(
          phase: VoiceTranslationPhase.preview,
          requestKey: requestKey,
          transcript: transcript,
          translatedText: translatedText,
          errorCode: 'telegram_send_confirmed_not_sent',
        );
        return;
      case SafeTelegramSendStatus.unknown:
        _state = VoiceTranslationState(
          phase: VoiceTranslationPhase.sendUncertain,
          requestKey: requestKey,
          transcript: transcript,
          translatedText: translatedText,
          errorCode: 'telegram_send_outcome_unknown',
        );
        return;
    }
  }

  void _ensureVoiceTranslationAvailable() {
    if (!allowVoiceTranslation) {
      throw StateError('voice translation is unavailable for this chat');
    }
  }

  Future<void> cancel() async {
    if (_state.phase == VoiceTranslationPhase.recording) {
      _operationVersion++;
      await _recorder.cancel();
      _state = const VoiceTranslationState(
        phase: VoiceTranslationPhase.cancelled,
      );
      return;
    }
    if (_state.phase == VoiceTranslationPhase.processing &&
        _state.requestKey != null) {
      final requestKey = _state.requestKey!;
      _operationVersion++;
      _state = VoiceTranslationState(
        phase: VoiceTranslationPhase.cancelled,
        requestKey: requestKey,
      );
      await _voiceApi.cancel(requestKey: requestKey);
    }
  }
}
