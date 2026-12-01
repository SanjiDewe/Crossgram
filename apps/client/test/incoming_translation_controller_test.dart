import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/incoming_translation_controller.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_api_port.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class FakeIncomingTranslationApi implements TranslationApiPort {
  final calls = <({ChatId chatId, String source, String target, String key})>[];
  final cancelled = <String>[];
  final pending = <String, Completer<TranslationApiResult>>{};
  bool holdRequests = false;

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
    if (holdRequests) {
      final completer = Completer<TranslationApiResult>();
      pending[requestKey] = completer;
      return completer.future;
    }
    return Future.value(
      TranslationApiResult(
        requestKey: requestKey,
        translatedText: 'translated:$sourceText',
        sourceCharacters: sourceText.length,
      ),
    );
  }
}

TelegramMessageUpdate message({
  ChatId chatId = const ChatId(1),
  int messageId = 10,
  String text = 'hello',
  bool isOutgoing = false,
  TelegramUpdateDelivery delivery = TelegramUpdateDelivery.live,
}) {
  return TelegramMessageUpdate(
    chatId: chatId,
    messageId: messageId,
    text: text,
    isOutgoing: isOutgoing,
    delivery: delivery,
  );
}

({IncomingTranslationController controller, ChatMessageReducer messages})
subject({
  required TranslationPreferences preferences,
  required FakeIncomingTranslationApi api,
}) {
  var requestNumber = 0;
  final messages = ChatMessageReducer();
  return (
    controller: IncomingTranslationController(
      preferences: preferences,
      translationApi: api,
      messages: messages,
      requestKeyFactory: () => 'incoming-${++requestNumber}',
    ),
    messages: messages,
  );
}

void main() {
  test('auto translates only a new live incoming text message', () async {
    final preferences = TranslationPreferences(
      defaultTargetLanguage: 'Indonesian',
    )..setAutoTranslateIncoming(const ChatId(1), true);
    final api = FakeIncomingTranslationApi();
    final (:controller, :messages) = subject(
      preferences: preferences,
      api: api,
    );

    await controller.onTelegramMessage(message());

    final state = messages.message(
      const MessageIdentity(chatId: ChatId(1), messageId: 10),
    );
    expect(api.calls.single.target, 'Indonesian');
    expect(state?.originalText, 'hello');
    expect(state?.translatedText, 'translated:hello');
    expect(state?.translationPhase, LocalTranslationPhase.translated);
    expect(messages.messages, hasLength(1));
  });

  test(
    'synchronized history is retained locally but never backfilled',
    () async {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Indonesian',
      )..setAutoTranslateIncoming(const ChatId(1), true);
      final api = FakeIncomingTranslationApi();
      final (:controller, :messages) = subject(
        preferences: preferences,
        api: api,
      );

      await controller.onTelegramMessage(
        message(delivery: TelegramUpdateDelivery.synchronized),
      );

      expect(api.calls, isEmpty);
      expect(
        messages.messages.single.translationPhase,
        LocalTranslationPhase.none,
      );
    },
  );

  test('manual translation works while auto translate is off', () async {
    final api = FakeIncomingTranslationApi();
    final (:controller, :messages) = subject(
      preferences: TranslationPreferences(defaultTargetLanguage: 'Indonesian'),
      api: api,
    );
    await controller.onTelegramMessage(
      message(delivery: TelegramUpdateDelivery.synchronized),
    );

    await controller.translateManually(chatId: const ChatId(1), messageId: 10);

    expect(api.calls, hasLength(1));
    expect(messages.messages.single.translatedText, 'translated:hello');
  });

  test(
    'replayed update does not duplicate a message or translation request',
    () async {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Indonesian',
      )..setAutoTranslateIncoming(const ChatId(1), true);
      final api = FakeIncomingTranslationApi();
      final (:controller, :messages) = subject(
        preferences: preferences,
        api: api,
      );
      final update = message();

      await controller.onTelegramMessage(update);
      await controller.onTelegramMessage(update);

      expect(messages.messages, hasLength(1));
      expect(api.calls, hasLength(1));
    },
  );

  test(
    'outgoing and blank updates never trigger incoming translation',
    () async {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Indonesian',
      )..setAutoTranslateIncoming(const ChatId(1), true);
      final api = FakeIncomingTranslationApi();
      final controller = subject(preferences: preferences, api: api).controller;

      await controller.onTelegramMessage(message(isOutgoing: true));
      await controller.onTelegramMessage(message(messageId: 11, text: '  '));

      expect(api.calls, isEmpty);
    },
  );

  test(
    'cancel suppresses a late result without creating a new message',
    () async {
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'Indonesian',
      )..setAutoTranslateIncoming(const ChatId(1), true);
      final api = FakeIncomingTranslationApi()..holdRequests = true;
      final (:controller, :messages) = subject(
        preferences: preferences,
        api: api,
      );

      final translating = controller.onTelegramMessage(message());
      await controller.cancel(chatId: const ChatId(1), messageId: 10);
      api.pending['incoming-1']!.complete(
        const TranslationApiResult(
          requestKey: 'incoming-1',
          translatedText: 'late translation',
          sourceCharacters: 5,
        ),
      );
      await translating;

      final state = messages.messages.single;
      expect(api.cancelled, ['incoming-1']);
      expect(state.translationPhase, LocalTranslationPhase.cancelled);
      expect(state.translatedText, isNull);
      expect(messages.messages, hasLength(1));
    },
  );

  test(
    'chat identity isolates target, state, and duplicate detection',
    () async {
      final preferences =
          TranslationPreferences(defaultTargetLanguage: 'English')
            ..setAutoTranslateIncoming(const ChatId(1), true)
            ..setAutoTranslateIncoming(const ChatId(2), true)
            ..setChatTargetLanguage(const ChatId(2), 'Japanese');
      final api = FakeIncomingTranslationApi();
      final (:controller, :messages) = subject(
        preferences: preferences,
        api: api,
      );

      await controller.onTelegramMessage(message());
      await controller.onTelegramMessage(message(chatId: const ChatId(2)));

      expect(api.calls.map((call) => call.target), ['English', 'Japanese']);
      expect(messages.messages, hasLength(2));
      expect(
        messages
            .message(const MessageIdentity(chatId: ChatId(1), messageId: 10))
            ?.translatedText,
        'translated:hello',
      );
      expect(
        messages
            .message(const MessageIdentity(chatId: ChatId(2), messageId: 10))
            ?.translatedText,
        'translated:hello',
      );
    },
  );

  test(
    'edited text keeps one identity and invalidates stale translation',
    () async {
      final api = FakeIncomingTranslationApi();
      final (:controller, :messages) = subject(
        preferences: TranslationPreferences(
          defaultTargetLanguage: 'Indonesian',
        ),
        api: api,
      );
      await controller.onTelegramMessage(
        message(delivery: TelegramUpdateDelivery.synchronized),
      );
      await controller.translateManually(
        chatId: const ChatId(1),
        messageId: 10,
      );

      await controller.onTelegramMessage(message(text: 'edited'));

      final state = messages.messages.single;
      expect(state.originalText, 'edited');
      expect(state.translatedText, isNull);
      expect(state.translationPhase, LocalTranslationPhase.none);
      expect(messages.messages, hasLength(1));
    },
  );
}
