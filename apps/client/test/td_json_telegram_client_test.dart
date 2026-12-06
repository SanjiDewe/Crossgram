import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_authorization_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_send_reconciliation.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_event_receiver.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_ffi.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_request_router.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_telegram_client.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/local_telegram_session_destroyer.dart';

final class _SentRequest {
  const _SentRequest(this.clientId, this.body);

  final int clientId;
  final Map<String, dynamic> body;
}

final class _FakeNative implements TdJsonNativePort {
  final sent = <_SentRequest>[];
  final executed = <Map<String, dynamic>>[];
  final incoming = Queue<String>();

  @override
  int createClientId() => 23;

  @override
  String? execute(String requestJson) {
    final body = jsonDecode(requestJson) as Map<String, dynamic>;
    executed.add(body);
    return jsonEncode({'@type': 'ok'});
  }

  @override
  String? receive(Duration timeout) =>
      incoming.isEmpty ? null : incoming.removeFirst();

  @override
  void send(int clientId, String requestJson) {
    final body = jsonDecode(requestJson) as Map<String, dynamic>;
    sent.add(_SentRequest(clientId, body));
    if (body['@type'] == 'getAuthorizationState') {
      incoming.add(
        jsonEncode({
          '@type': 'authorizationStateWaitTdlibParameters',
          '@extra': body['@extra'],
          '@client_id': clientId,
        }),
      );
    } else if (body['@type'] == 'setTdlibParameters' ||
        body['@type'] == 'close') {
      incoming.add(
        jsonEncode({
          '@type': 'ok',
          '@extra': body['@extra'],
          '@client_id': clientId,
        }),
      );
    }
  }
}

final class _FakeDestroyer implements LocalTelegramSessionDestroyer {
  int calls = 0;

  @override
  Future<LocalTelegramDeletionResult> destroy(
    TelegramClientConfiguration configuration,
  ) async {
    calls += 1;
    return const LocalTelegramDeletionResult(
      databaseDeleted: true,
      encryptionKeyDeleted: true,
      cacheDeleted: true,
    );
  }
}

final class _Harness {
  _Harness({Duration sendTimeout = const Duration(seconds: 1)}) {
    router = TdJsonRequestRouter(native);
    client = TdJsonTelegramClient(
      router: router,
      receiver: TdJsonEventReceiver(
        router,
        pollInterval: const Duration(milliseconds: 1),
      ),
      sessionDestroyer: destroyer,
      sendConfirmationTimeout: sendTimeout,
    );
  }

  final native = _FakeNative();
  final destroyer = _FakeDestroyer();
  late final TdJsonRequestRouter router;
  late final TdJsonTelegramClient client;

  static const configuration = TelegramClientConfiguration(
    apiId: 12345,
    apiHash: 'injected-api-hash',
    databaseDirectory: 'local-db',
    filesDirectory: 'local-files',
    databaseEncryptionKey: [1, 2, 3, 4],
    systemLanguageCode: 'id-ID',
    deviceModel: 'test-device',
    systemVersion: 'test-os',
    applicationVersion: '1.0.0',
  );

  Future<void> start() => client.start(configuration);

  void update(Map<String, dynamic> body) {
    native.incoming.add(jsonEncode({...body, '@client_id': 23}));
  }

  Future<_SentRequest> requestAt(int index, String type) async {
    List<_SentRequest> requests() => native.sent.where((request) {
      final requestType = request.body['@type'];
      if (type == 'setTdlibParameters') {
        return requestType == type;
      }
      return requestType != 'getAuthorizationState' &&
          requestType != 'setTdlibParameters';
    }).toList();

    for (
      var attempt = 0;
      attempt < 100 && requests().length <= index;
      attempt++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final matchingRequests = requests();
    expect(matchingRequests.length, greaterThan(index));
    final request = matchingRequests[index];
    expect(request.body['@type'], type);
    return request;
  }

  void respond(_SentRequest request, Map<String, dynamic> body) {
    native.incoming.add(
      jsonEncode({
        ...body,
        '@extra': request.body['@extra'],
        '@client_id': request.clientId,
      }),
    );
  }

  Future<void> close() => client.close();
}

void main() {
  test(
    'start requests TDLib auth state and lowers verbose native logging',
    () async {
      final harness = _Harness();
      await harness.start();

      await harness.requestAt(0, 'setTdlibParameters');
      expect(harness.native.sent.first.body['@type'], 'getAuthorizationState');
      expect(harness.native.executed, [
        {'@type': 'setLogVerbosityLevel', 'new_verbosity_level': 1},
      ]);
      await _waitForState<TelegramAuthorizationInitializing>(harness.client);
      await harness.close();
    },
  );

  test(
    'authorization config is injected and sensitive inputs stay local',
    () async {
      final harness = _Harness();
      await harness.start();
      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {
          '@type': 'authorizationStateWaitTdlibParameters',
        },
      });

      final parameters = await harness.requestAt(0, 'setTdlibParameters');
      expect(parameters.body['api_id'], 12345);
      expect(parameters.body['api_hash'], 'injected-api-hash');
      expect(parameters.body['database_encryption_key'], 'AQIDBA==');
      expect(parameters.body['use_secret_chats'], isFalse);
      harness.respond(parameters, {'@type': 'ok'});

      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {'@type': 'authorizationStateWaitPhoneNumber'},
      });
      await _waitForState<TelegramAuthorizationWaitPhoneNumber>(harness.client);
      final phoneFuture = harness.client.submitPhoneNumber('+628123456789');
      final phone = await harness.requestAt(0, 'setAuthenticationPhoneNumber');
      expect(phone.body['phone_number'], '+628123456789');
      expect(phone.body['settings'], isNull);
      harness.respond(phone, {'@type': 'ok'});
      await phoneFuture;

      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {'@type': 'authorizationStateWaitCode'},
      });
      await _waitForState<TelegramAuthorizationWaitCode>(harness.client);
      final codeFuture = harness.client.submitAuthenticationCode('24680');
      final code = await harness.requestAt(1, 'checkAuthenticationCode');
      expect(code.body['code'], '24680');
      harness.respond(code, {'@type': 'ok'});
      await codeFuture;

      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {
          '@type': 'authorizationStateWaitPassword',
          'password_hint': 'local hint',
        },
      });
      final passwordState =
          await _waitForState<TelegramAuthorizationWaitPassword>(
            harness.client,
          );
      expect(passwordState.hint, 'local hint');
      final passwordFuture = harness.client.submitPassword(
        'local-only-password',
      );
      final password = await harness.requestAt(
        2,
        'checkAuthenticationPassword',
      );
      expect(password.body['password'], 'local-only-password');
      harness.respond(password, {'@type': 'ok'});
      await passwordFuture;

      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {'@type': 'authorizationStateReady'},
      });
      await _waitForState<TelegramAuthorizationReady>(harness.client);
      await harness.close();
    },
  );

  test(
    'event stream distinguishes synchronized and live text updates',
    () async {
      final harness = _Harness();
      await harness.start();
      final messages = <TelegramMessageUpdate>[];
      final subscription = harness.client.updates
          .where((update) => update is TelegramMessageUpdate)
          .cast<TelegramMessageUpdate>()
          .listen(messages.add);

      harness.update({
        '@type': 'updateNewMessage',
        'message': _textMessage(id: 10, isFromOffline: true),
      });
      harness.update({
        '@type': 'updateConnectionState',
        'state': {'@type': 'connectionStateReady'},
      });
      harness.update({
        '@type': 'updateNewMessage',
        'message': _textMessage(id: 11, isFromOffline: false),
      });
      await _waitUntil(() => messages.length == 2);

      expect(messages[0].delivery, TelegramUpdateDelivery.synchronized);
      expect(messages[1].delivery, TelegramUpdateDelivery.live);
      expect(messages[1].text, 'hello 11');
      await subscription.cancel();
      await harness.close();
    },
  );

  test('loads only private chats and maps last activity', () async {
    final harness = _Harness();
    await harness.start();

    final resultFuture = harness.client.loadPrivateChats(limit: 20);
    final load = await harness.requestAt(0, 'loadChats');
    harness.respond(load, {'@type': 'ok'});
    final list = await harness.requestAt(1, 'getChats');
    harness.respond(list, {
      '@type': 'chats',
      'total_count': 2,
      'chat_ids': [101, -202],
    });
    final privateChat = await harness.requestAt(2, 'getChat');
    harness.respond(privateChat, {
      '@type': 'chat',
      'id': 101,
      'title': 'Private user',
      'type': {'@type': 'chatTypePrivate', 'user_id': 77},
      'last_message': {'date': 1700000000},
    });
    final groupChat = await harness.requestAt(3, 'getChat');
    harness.respond(groupChat, {
      '@type': 'chat',
      'id': -202,
      'title': 'Group',
      'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 88},
      'last_message': null,
    });

    final result = await resultFuture;
    expect(result, hasLength(1));
    expect(result.single.chatId, const ChatId(101));
    expect(result.single.title, 'Private user');
    expect(result.single.lastActivityUnixMilliseconds, 1700000000000);
    await harness.close();
  });

  test(
    'loads text history as synchronized messages for the requested chat',
    () async {
      final harness = _Harness();
      await harness.start();

      final historyFuture = harness.client.loadTextHistory(
        chatId: const ChatId(55),
        limit: 20,
      );
      final history = await harness.requestAt(0, 'getChatHistory');
      expect(history.body['chat_id'], 55);
      expect(history.body['from_message_id'], 0);
      expect(history.body['offset'], 0);
      expect(history.body['limit'], 20);
      expect(history.body['only_local'], isFalse);
      harness.respond(history, {
        '@type': 'messages',
        'total_count': 3,
        'messages': [
          _textMessage(id: 3, isFromOffline: false),
          {..._textMessage(id: 2, isFromOffline: false), 'chat_id': 99},
          _textMessage(id: 1, isFromOffline: true),
        ],
      });

      final messages = await historyFuture;
      expect(messages, hasLength(2));
      expect(messages.map((message) => message.messageId), [1, 3]);
      expect(
        messages.every(
          (message) => message.delivery == TelegramUpdateDelivery.synchronized,
        ),
        isTrue,
      );
      await harness.close();
    },
  );

  test(
    'send waits for authoritative success and deduplicates by key',
    () async {
      final harness = _Harness();
      await harness.start();

      final sendFuture = harness.client.sendText(
        chatId: const ChatId(55),
        text: 'translated text',
        idempotencyKey: 'send-1',
      );
      final send = await harness.requestAt(0, 'sendMessage');
      final options = send.body['options'] as Map<String, dynamic>;
      final content =
          send.body['input_message_content'] as Map<String, dynamic>;
      final formattedText = content['text'] as Map<String, dynamic>;
      expect(formattedText['text'], 'translated text');
      expect(options['sending_id'], isPositive);
      harness.respond(send, {
        ..._textMessage(id: -10, isFromOffline: false),
        '@type': 'message',
        'sending_state': {
          '@type': 'messageSendingStatePending',
          'sending_id': options['sending_id'],
        },
      });
      harness.update({
        '@type': 'updateMessageSendSucceeded',
        'old_message_id': -10,
        'message': {
          ..._textMessage(id: 700, isFromOffline: false),
          'sending_state': null,
        },
      });

      final receipt = await sendFuture;
      expect(receipt.messageId, 700);
      final reconciliation = await harness.client.reconcileTextSend(
        chatId: const ChatId(55),
        idempotencyKey: 'send-1',
      );
      expect(reconciliation.status, TelegramSendReconciliationStatus.sent);

      final duplicate = await harness.client.sendText(
        chatId: const ChatId(55),
        text: 'translated text',
        idempotencyKey: 'send-1',
      );
      expect(duplicate.messageId, 700);
      expect(
        harness.native.sent.where(
          (item) => item.body['@type'] == 'sendMessage',
        ),
        hasLength(1),
      );
      await harness.close();
    },
  );

  test(
    'reply, edit, delete, and forward use the pinned TDLib JSON contract',
    () async {
      final harness = _Harness();
      await harness.start();

      final replyFuture = harness.client.replyText(
        chatId: const ChatId(55),
        replyToMessageId: 70,
        text: 'reply text',
        idempotencyKey: 'reply-1',
      );
      final reply = await harness.requestAt(0, 'sendMessage');
      expect(reply.body['reply_to'], {
        '@type': 'inputMessageReplyToMessage',
        'message_id': 70,
        'quote': null,
        'checklist_task_id': 0,
        'poll_option_id': '',
      });
      final replyOptions = reply.body['options'] as Map<String, dynamic>;
      harness.respond(reply, {
        ..._textMessage(id: -71, isFromOffline: false),
        '@type': 'message',
        'sending_state': {
          '@type': 'messageSendingStatePending',
          'sending_id': replyOptions['sending_id'],
        },
      });
      harness.update({
        '@type': 'updateMessageSendSucceeded',
        'old_message_id': -71,
        'message': {
          ..._textMessage(id: 701, isFromOffline: false),
          'sending_state': null,
        },
      });
      expect((await replyFuture).messageId, 701);

      final editFuture = harness.client.editText(
        chatId: const ChatId(55),
        messageId: 701,
        text: 'edited text',
      );
      final edit = await harness.requestAt(1, 'editMessageText');
      expect(edit.body['chat_id'], 55);
      expect(edit.body['message_id'], 701);
      final editContent =
          edit.body['input_message_content'] as Map<String, dynamic>;
      expect(
        (editContent['text'] as Map<String, dynamic>)['text'],
        'edited text',
      );
      harness.respond(edit, _textMessage(id: 701, isFromOffline: false));
      await editFuture;

      final deleteFuture = harness.client.deleteMessage(
        chatId: const ChatId(55),
        messageId: 701,
        revoke: true,
      );
      final delete = await harness.requestAt(2, 'deleteMessages');
      expect(delete.body['message_ids'], [701]);
      expect(delete.body['revoke'], isTrue);
      harness.respond(delete, {'@type': 'ok'});
      await deleteFuture;

      final forwardFuture = harness.client.forwardMessage(
        fromChatId: const ChatId(55),
        messageId: 702,
        toChatId: const ChatId(99),
      );
      final forward = await harness.requestAt(3, 'forwardMessages');
      expect(forward.body['chat_id'], 99);
      expect(forward.body['from_chat_id'], 55);
      expect(forward.body['message_ids'], [702]);
      expect(forward.body['send_copy'], isFalse);
      harness.respond(forward, {
        '@type': 'messages',
        'total_count': 1,
        'messages': [
          {..._textMessage(id: 990, isFromOffline: false), 'chat_id': 99},
        ],
      });
      final forwarded = await forwardFuture;
      expect(forwarded.forwardedMessageId, 990);
      expect(forwarded.toChatId, const ChatId(99));
      await harness.close();
    },
  );

  test(
    'edited and deleted TDLib updates preserve one local identity',
    () async {
      final harness = _Harness();
      await harness.start();
      final updates = <TelegramUpdate>[];
      final subscription = harness.client.updates.listen(updates.add);
      harness.update({
        '@type': 'updateConnectionState',
        'state': {'@type': 'connectionStateReady'},
      });
      harness.update({
        '@type': 'updateNewMessage',
        'message': _textMessage(id: 80, isFromOffline: false),
      });
      harness.update({
        '@type': 'updateMessageContent',
        'chat_id': 55,
        'message_id': 80,
        'new_content': {
          '@type': 'messageText',
          'text': {
            '@type': 'formattedText',
            'text': 'edited 80',
            'entities': <Object?>[],
          },
        },
      });
      harness.update({
        '@type': 'updateDeleteMessages',
        'chat_id': 55,
        'message_ids': [80],
        'is_permanent': true,
        'from_cache': false,
      });
      await _waitUntil(
        () =>
            updates.whereType<TelegramMessageUpdate>().length == 2 &&
            updates.whereType<TelegramMessagesDeletedUpdate>().length == 1,
      );

      final messages = updates.whereType<TelegramMessageUpdate>().toList();
      expect(messages[0].messageId, messages[1].messageId);
      expect(messages[1].text, 'edited 80');
      final deleted = updates.whereType<TelegramMessagesDeletedUpdate>().single;
      expect(deleted.messageIds, [80]);
      expect(deleted.isPermanent, isTrue);
      await subscription.cancel();
      await harness.close();
    },
  );

  test(
    'send lifecycle emits TDLib-owned identity and read status updates',
    () async {
      final harness = _Harness();
      await harness.start();
      final updates = <TelegramUpdate>[];
      final subscription = harness.client.updates.listen(updates.add);
      harness.update({
        '@type': 'updateConnectionState',
        'state': {'@type': 'connectionStateReady'},
      });
      harness.update({
        '@type': 'updateNewMessage',
        'message': {
          ..._textMessage(id: -90, isFromOffline: false),
          'is_outgoing': true,
          'sending_state': {
            '@type': 'messageSendingStatePending',
            'sending_id': 44,
          },
        },
      });
      harness.update({
        '@type': 'updateMessageSendAcknowledged',
        'chat_id': 55,
        'message_id': -90,
      });
      harness.update({
        '@type': 'updateMessageSendSucceeded',
        'old_message_id': -90,
        'message': {
          ..._textMessage(id: 900, isFromOffline: false),
          'is_outgoing': true,
          'sending_state': null,
        },
      });
      harness.update({
        '@type': 'updateChatReadOutbox',
        'chat_id': 55,
        'last_read_outbox_message_id': 900,
      });
      await _waitUntil(
        () =>
            updates.whereType<TelegramMessageIdentityChangedUpdate>().length ==
                1 &&
            updates.whereType<TelegramOutgoingReadUpdate>().length == 1,
      );

      final pending = updates.whereType<TelegramMessageUpdate>().single;
      expect(pending.messageId, -90);
      expect(pending.status, TelegramMessageStatus.sending);
      final replaced = updates
          .whereType<TelegramMessageIdentityChangedUpdate>()
          .single;
      expect(replaced.oldMessageId, -90);
      expect(replaced.message.messageId, 900);
      expect(replaced.message.status, TelegramMessageStatus.sent);
      expect(
        updates
            .whereType<TelegramOutgoingReadUpdate>()
            .single
            .lastReadMessageId,
        900,
      );
      await subscription.cancel();
      await harness.close();
    },
  );

  test('failed and timed-out sends reconcile without blind resend', () async {
    final failedHarness = _Harness();
    await failedHarness.start();
    final failedFuture = failedHarness.client.sendText(
      chatId: const ChatId(9),
      text: 'one attempt',
      idempotencyKey: 'failed-send',
    );
    final failedRequest = await failedHarness.requestAt(0, 'sendMessage');
    final failedOptions = failedRequest.body['options'] as Map<String, dynamic>;
    failedHarness.respond(failedRequest, {
      ..._textMessage(id: -20, isFromOffline: false),
      '@type': 'message',
      'sending_state': {
        '@type': 'messageSendingStatePending',
        'sending_id': failedOptions['sending_id'],
      },
    });
    failedHarness.update({
      '@type': 'updateMessageSendFailed',
      'old_message_id': -20,
      'message': _textMessage(id: -20, isFromOffline: false),
      'error': {'@type': 'error', 'code': 400, 'message': 'rejected'},
    });
    await expectLater(failedFuture, throwsA(isA<TelegramSendRejected>()));
    final failedResolution = await failedHarness.client.reconcileTextSend(
      chatId: const ChatId(9),
      idempotencyKey: 'failed-send',
    );
    expect(
      failedResolution.status,
      TelegramSendReconciliationStatus.confirmedNotSent,
    );
    final safeResolution = await sendTextWithReconciliation(
      telegramClient: failedHarness.client,
      chatId: const ChatId(9),
      text: 'must not resend',
      idempotencyKey: 'failed-send',
    );
    expect(safeResolution.status, SafeTelegramSendStatus.confirmedNotSent);
    expect(
      failedHarness.native.sent.where(
        (item) => item.body['@type'] == 'sendMessage',
      ),
      hasLength(1),
    );
    await failedHarness.close();

    final timeoutHarness = _Harness(
      sendTimeout: const Duration(milliseconds: 20),
    );
    await timeoutHarness.start();
    final timeoutFuture = timeoutHarness.client.sendText(
      chatId: const ChatId(9),
      text: 'uncertain attempt',
      idempotencyKey: 'timeout-send',
    );
    final timeoutRequest = await timeoutHarness.requestAt(0, 'sendMessage');
    final timeoutOptions =
        timeoutRequest.body['options'] as Map<String, dynamic>;
    timeoutHarness.respond(timeoutRequest, {
      ..._textMessage(id: -30, isFromOffline: false),
      '@type': 'message',
      'sending_state': {
        '@type': 'messageSendingStatePending',
        'sending_id': timeoutOptions['sending_id'],
      },
    });
    await expectLater(
      timeoutFuture,
      throwsA(isA<TelegramSendOutcomeUnknown>()),
    );
    final timeoutResolution = await timeoutHarness.client.reconcileTextSend(
      chatId: const ChatId(9),
      idempotencyKey: 'timeout-send',
    );
    expect(timeoutResolution.status, TelegramSendReconciliationStatus.unknown);
    await expectLater(
      timeoutHarness.client.sendText(
        chatId: const ChatId(9),
        text: 'must not resend',
        idempotencyKey: 'timeout-send',
      ),
      throwsA(isA<TelegramSendOutcomeUnknown>()),
    );
    expect(
      timeoutHarness.native.sent.where(
        (item) => item.body['@type'] == 'sendMessage',
      ),
      hasLength(1),
    );
    await timeoutHarness.close();
  });

  test(
    'getMe maps actual TDLib identity and destroy uses injected owner',
    () async {
      final harness = _Harness();
      await harness.start();
      final accountFuture = harness.client.getMe();
      final getMe = await harness.requestAt(0, 'getMe');
      harness.respond(getMe, {
        '@type': 'user',
        'id': 987654321,
        'first_name': 'Sanova',
        'last_name': 'User',
      });
      final account = await accountFuture;
      expect(account.userId, 987654321);
      expect(account.displayName, 'Sanova User');

      final deletion = await harness.client.destroyLocalSession();
      expect(deletion.isComplete, isTrue);
      expect(harness.destroyer.calls, 1);
    },
  );
}

Map<String, dynamic> _textMessage({
  required int id,
  required bool isFromOffline,
}) => {
  'id': id,
  'chat_id': 55,
  'date': 1700000000,
  'is_outgoing': false,
  'is_from_offline': isFromOffline,
  'sending_state': null,
  'content': {
    '@type': 'messageText',
    'text': {'@type': 'formattedText', 'text': 'hello $id', 'entities': []},
  },
};

Future<T> _waitForState<T extends TelegramAuthorizationState>(
  TdJsonTelegramClient client,
) async {
  if (client.authorizationState is T) {
    return client.authorizationState as T;
  }
  return client.authorizationStates
      .where((state) => state is T)
      .cast<T>()
      .first
      .timeout(const Duration(seconds: 1));
}

Future<void> _waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 100 && !condition(); attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  expect(condition(), isTrue);
}
