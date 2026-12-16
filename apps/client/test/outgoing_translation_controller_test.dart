import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/outgoing_translation_controller.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_api_port.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class FakeTranslationApi implements TranslationApiPort {
  String translatedText = 'Halo';
  Completer<TranslationApiResult>? pending;
  final cancelled = <String>[];
  final calls = <({ChatId chatId, String source, String target, String key})>[];

  @override
  Future<void> cancel({required String requestKey}) async {
    cancelled.add(requestKey);
  }

  @override
  Future<TranslationApiResult> translate({
    required String requestKey,
    required ChatId chatId,
    required String sourceText,
    required String targetLanguage,
  }) {
    calls.add((
      chatId: chatId,
      source: sourceText,
      target: targetLanguage,
      key: requestKey,
    ));
    final completer = pending;
    if (completer != null) {
      return completer.future;
    }
    return Future.value(
      TranslationApiResult(
        requestKey: requestKey,
        translatedText: translatedText,
        sourceCharacters: sourceText.length,
      ),
    );
  }
}

final class FakeTelegramClient implements TelegramClientPort {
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
      const TelegramAccount(userId: 1, displayName: 'Test');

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

OutgoingTranslationController controller({
  required TranslationPreferences preferences,
  required FakeTranslationApi api,
  required FakeTelegramClient telegram,
  ChatId chatId = const ChatId(1),
}) {
  var requestNumber = 0;
  return OutgoingTranslationController(
    chatId: chatId,
    preferences: preferences,
    translationApi: api,
    telegramClient: telegram,
    requestKeyFactory: () => 'request-${++requestNumber}',
  );
}

void main() {
  test(
    'default flow previews and sends the edited translation exactly',
    () async {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Indonesian',
      );
      final api = FakeTranslationApi();
      final telegram = FakeTelegramClient();
      final subject = controller(
        preferences: preferences,
        api: api,
        telegram: telegram,
      );

      await subject.translate('Hello');

      expect(subject.state.phase, OutgoingTranslationPhase.preview);
      expect(telegram.sent, isEmpty);
      subject.editPreview('Halo, sudah diedit');
      await subject.sendPreview();
      expect(telegram.sent.single.text, 'Halo, sudah diedit');
      expect(telegram.sent.single.text, isNot('Hello'));
      expect(subject.state.phase, OutgoingTranslationPhase.sent);
    },
  );

  test('Send Directly sends only the non-empty translated result', () async {
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'Indonesian',
    )..setSendDirectly(true);
    final api = FakeTranslationApi();
    final telegram = FakeTelegramClient();
    final subject = controller(
      preferences: preferences,
      api: api,
      telegram: telegram,
    );

    await subject.translate('Hello');

    expect(telegram.sent.single.text, 'Halo');
    expect(subject.state.phase, OutgoingTranslationPhase.sent);
  });

  test('empty translation blocks sending with no source fallback', () async {
    final api = FakeTranslationApi()..translatedText = '   ';
    final telegram = FakeTelegramClient();
    final subject = controller(
      preferences: TranslationPreferences(defaultTargetLanguage: 'Indonesian')
        ..setSendDirectly(true),
      api: api,
      telegram: telegram,
    );

    await subject.translate('Never send this source');

    expect(subject.state.phase, OutgoingTranslationPhase.failed);
    expect(telegram.sent, isEmpty);
  });

  test('cancel discards a late provider result', () async {
    final api = FakeTranslationApi();
    final pending = Completer<TranslationApiResult>();
    api.pending = pending;
    final telegram = FakeTelegramClient();
    final subject = controller(
      preferences: TranslationPreferences(defaultTargetLanguage: 'Indonesian'),
      api: api,
      telegram: telegram,
    );

    final translating = subject.translate('Hello');
    await subject.cancel();
    pending.complete(
      const TranslationApiResult(
        requestKey: 'request-1',
        translatedText: 'Late result',
        sourceCharacters: 5,
      ),
    );
    await translating;

    expect(subject.state.phase, OutgoingTranslationPhase.cancelled);
    expect(api.cancelled, ['request-1']);
    expect(telegram.sent, isEmpty);
  });

  test('chat controllers keep target and draft state isolated', () async {
    final preferences = TranslationPreferences(defaultTargetLanguage: 'English')
      ..setChatTargetLanguage(const ChatId(2), 'Japanese');
    final api = FakeTranslationApi();
    final telegram = FakeTelegramClient();
    final first = controller(
      preferences: preferences,
      api: api,
      telegram: telegram,
    );
    final second = controller(
      preferences: preferences,
      api: api,
      telegram: telegram,
      chatId: const ChatId(2),
    );

    await first.translate('First');
    await second.translate('Second');

    expect(api.calls[0].target, 'English');
    expect(api.calls[1].target, 'Japanese');
    expect(first.state.sourceText, 'First');
    expect(second.state.sourceText, 'Second');
  });

  test(
    'unknown send is reconciled as sent without transmitting twice',
    () async {
      final telegram = FakeTelegramClient()
        ..sendError = const TelegramSendOutcomeUnknown()
        ..reconciliation = const TelegramSendReconciliation.sent(
          TelegramSendReceipt(
            chatId: ChatId(1),
            messageId: 9001,
            idempotencyKey: 'request-1',
          ),
        );
      final subject = controller(
        preferences: TranslationPreferences(
          defaultTargetLanguage: 'Indonesian',
        ),
        api: FakeTranslationApi(),
        telegram: telegram,
      );

      await subject.translate('Hello');
      await subject.sendPreview();

      expect(subject.state.phase, OutgoingTranslationPhase.sent);
      expect(telegram.sent, hasLength(1));
      expect(telegram.reconciled.single.key, 'request-1');
    },
  );

  test(
    'unresolved send blocks blind resend until reconciliation succeeds',
    () async {
      final telegram = FakeTelegramClient()
        ..sendError = const TelegramSendOutcomeUnknown();
      final subject = controller(
        preferences: TranslationPreferences(
          defaultTargetLanguage: 'Indonesian',
        ),
        api: FakeTranslationApi(),
        telegram: telegram,
      );

      await subject.translate('Hello');
      await subject.sendPreview();

      expect(subject.state.phase, OutgoingTranslationPhase.sendUncertain);
      expect(subject.state.errorMessage, 'telegram_send_outcome_unknown');
      await expectLater(subject.sendPreview(), throwsStateError);
      await expectLater(subject.translate('Another'), throwsStateError);
      expect(telegram.sent, hasLength(1));

      telegram.reconciliation = const TelegramSendReconciliation.sent(
        TelegramSendReceipt(
          chatId: ChatId(1),
          messageId: 9002,
          idempotencyKey: 'request-1',
        ),
      );
      await subject.reconcileSend();

      expect(subject.state.phase, OutgoingTranslationPhase.sent);
      expect(telegram.sent, hasLength(1));
      expect(telegram.reconciled, hasLength(2));
    },
  );

  test('authoritative not-sent result permits one safe retry', () async {
    final telegram = FakeTelegramClient()
      ..sendError = const TelegramSendOutcomeUnknown()
      ..reconciliation = const TelegramSendReconciliation.confirmedNotSent();
    final subject = controller(
      preferences: TranslationPreferences(defaultTargetLanguage: 'Indonesian'),
      api: FakeTranslationApi(),
      telegram: telegram,
    );

    await subject.translate('Hello');
    await subject.sendPreview();

    expect(subject.state.phase, OutgoingTranslationPhase.preview);
    expect(subject.state.errorMessage, 'telegram_send_confirmed_not_sent');
    telegram.sendError = null;
    await subject.sendPreview();

    expect(subject.state.phase, OutgoingTranslationPhase.sent);
    expect(telegram.sent, hasLength(2));
  });
}
