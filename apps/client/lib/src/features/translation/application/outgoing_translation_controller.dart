import '../../chat/domain/chat_id.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/application/telegram_send_reconciliation.dart';
import 'translation_api_port.dart';
import 'translation_preferences.dart';

enum OutgoingTranslationPhase {
  idle,
  translating,
  preview,
  sending,
  reconciling,
  sendUncertain,
  sent,
  cancelled,
  failed,
}

final class OutgoingTranslationState {
  const OutgoingTranslationState({
    required this.phase,
    this.sourceText,
    this.previewText,
    this.requestKey,
    this.errorMessage,
  });

  const OutgoingTranslationState.idle()
    : this(phase: OutgoingTranslationPhase.idle);

  final OutgoingTranslationPhase phase;
  final String? sourceText;
  final String? previewText;
  final String? requestKey;
  final String? errorMessage;
}

final class OutgoingTranslationController {
  factory OutgoingTranslationController({
    required ChatId chatId,
    required TranslationPreferences preferences,
    required TranslationApiPort translationApi,
    required TelegramClientPort telegramClient,
    required String Function() requestKeyFactory,
  }) {
    return OutgoingTranslationController._(
      chatId: chatId,
      preferences: preferences,
      translationApi: translationApi,
      telegramClient: telegramClient,
      requestKeyFactory: requestKeyFactory,
    );
  }

  OutgoingTranslationController._({
    required this.chatId,
    required this._preferences,
    required this._translationApi,
    required this._telegramClient,
    required this._requestKeyFactory,
  });

  final ChatId chatId;
  final TranslationPreferences _preferences;
  final TranslationApiPort _translationApi;
  final TelegramClientPort _telegramClient;
  final String Function() _requestKeyFactory;

  OutgoingTranslationState _state = const OutgoingTranslationState.idle();
  int _operationVersion = 0;

  OutgoingTranslationState get state => _state;

  Future<void> translate(String sourceText) async {
    if (_state.phase == OutgoingTranslationPhase.sending ||
        _state.phase == OutgoingTranslationPhase.reconciling ||
        _state.phase == OutgoingTranslationPhase.sendUncertain) {
      throw StateError('the previous Telegram send is not resolved');
    }
    final normalized = sourceText.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(sourceText, 'sourceText', 'must not be blank');
    }
    final requestKey = _requestKeyFactory();
    final operationVersion = ++_operationVersion;
    _state = OutgoingTranslationState(
      phase: OutgoingTranslationPhase.translating,
      sourceText: sourceText,
      requestKey: requestKey,
    );
    try {
      final result = await _translationApi.translate(
        requestKey: requestKey,
        chatId: chatId,
        sourceText: sourceText,
        targetLanguage: _preferences.settingsFor(chatId).targetLanguage,
      );
      if (operationVersion != _operationVersion ||
          _state.phase == OutgoingTranslationPhase.cancelled) {
        return;
      }
      final translated = result.translatedText.trim();
      if (translated.isEmpty) {
        _state = OutgoingTranslationState(
          phase: OutgoingTranslationPhase.failed,
          sourceText: sourceText,
          requestKey: requestKey,
          errorMessage: 'Translation result is empty',
        );
        return;
      }
      _state = OutgoingTranslationState(
        phase: OutgoingTranslationPhase.preview,
        sourceText: sourceText,
        previewText: result.translatedText,
        requestKey: requestKey,
      );
      if (_preferences.sendDirectly) {
        await sendPreview();
      }
    } on Object catch (error) {
      if (operationVersion != _operationVersion ||
          _state.phase == OutgoingTranslationPhase.cancelled) {
        return;
      }
      _state = OutgoingTranslationState(
        phase: OutgoingTranslationPhase.failed,
        sourceText: sourceText,
        requestKey: requestKey,
        errorMessage: error.runtimeType.toString(),
      );
    }
  }

  void editPreview(String value) {
    if (_state.phase != OutgoingTranslationPhase.preview) {
      throw StateError('translation is not awaiting preview');
    }
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'preview must not be blank');
    }
    _state = OutgoingTranslationState(
      phase: OutgoingTranslationPhase.preview,
      sourceText: _state.sourceText,
      previewText: value,
      requestKey: _state.requestKey,
    );
  }

  Future<void> sendPreview() async {
    if (_state.phase != OutgoingTranslationPhase.preview ||
        _state.previewText == null ||
        _state.requestKey == null) {
      throw StateError('no translated preview is ready');
    }
    final text = _state.previewText!;
    final source = _state.sourceText;
    final requestKey = _state.requestKey!;
    _state = OutgoingTranslationState(
      phase: OutgoingTranslationPhase.sending,
      sourceText: source,
      previewText: text,
      requestKey: requestKey,
    );
    try {
      final result = await sendTextWithReconciliation(
        telegramClient: _telegramClient,
        chatId: chatId,
        text: text,
        idempotencyKey: requestKey,
      );
      _applySendResult(
        result,
        sourceText: source,
        previewText: text,
        requestKey: requestKey,
      );
    } on Object catch (error) {
      _state = OutgoingTranslationState(
        phase: OutgoingTranslationPhase.failed,
        sourceText: source,
        previewText: text,
        requestKey: requestKey,
        errorMessage: error.runtimeType.toString(),
      );
    }
  }

  Future<void> reconcileSend() async {
    if (_state.phase != OutgoingTranslationPhase.sendUncertain ||
        _state.previewText == null ||
        _state.requestKey == null) {
      throw StateError('no uncertain Telegram send requires reconciliation');
    }
    final source = _state.sourceText;
    final text = _state.previewText!;
    final requestKey = _state.requestKey!;
    _state = OutgoingTranslationState(
      phase: OutgoingTranslationPhase.reconciling,
      sourceText: source,
      previewText: text,
      requestKey: requestKey,
    );
    final result = await reconcileTextSend(
      telegramClient: _telegramClient,
      chatId: chatId,
      idempotencyKey: requestKey,
    );
    _applySendResult(
      result,
      sourceText: source,
      previewText: text,
      requestKey: requestKey,
    );
  }

  void _applySendResult(
    SafeTelegramSendResult result, {
    required String? sourceText,
    required String previewText,
    required String requestKey,
  }) {
    switch (result.status) {
      case SafeTelegramSendStatus.sent:
        _state = OutgoingTranslationState(
          phase: OutgoingTranslationPhase.sent,
          sourceText: sourceText,
          previewText: previewText,
          requestKey: requestKey,
        );
        return;
      case SafeTelegramSendStatus.confirmedNotSent:
        _state = OutgoingTranslationState(
          phase: OutgoingTranslationPhase.preview,
          sourceText: sourceText,
          previewText: previewText,
          requestKey: requestKey,
          errorMessage: 'telegram_send_confirmed_not_sent',
        );
        return;
      case SafeTelegramSendStatus.unknown:
        _state = OutgoingTranslationState(
          phase: OutgoingTranslationPhase.sendUncertain,
          sourceText: sourceText,
          previewText: previewText,
          requestKey: requestKey,
          errorMessage: 'telegram_send_outcome_unknown',
        );
        return;
    }
  }

  Future<void> retranslate() async {
    final source = _state.sourceText;
    if (source == null) {
      throw StateError('no source draft is available');
    }
    await translate(source);
  }

  Future<void> cancel() async {
    final requestKey = _state.requestKey;
    if (_state.phase != OutgoingTranslationPhase.translating ||
        requestKey == null) {
      return;
    }
    _operationVersion++;
    _state = OutgoingTranslationState(
      phase: OutgoingTranslationPhase.cancelled,
      sourceText: _state.sourceText,
      requestKey: requestKey,
    );
    await _translationApi.cancel(requestKey: requestKey);
  }
}
