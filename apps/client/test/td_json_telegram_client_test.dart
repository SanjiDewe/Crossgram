import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_authorization_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_content_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_media_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_member_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_media_search_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_chat_search_port.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_send_reconciliation.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_story_models.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_payment_models.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_secret_chat_models.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_sticker_models.dart';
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
    const metadataRequests = {
      'getUser',
      'getBasicGroup',
      'getSupergroup',
      'getBasicGroupFullInfo',
      'getSupergroupFullInfo',
    };
    List<_SentRequest> requests() => native.sent.where((request) {
      final requestType = request.body['@type'];
      if (requestType == 'getAuthorizationState' ||
          requestType == 'setTdlibParameters') {
        return type == requestType;
      }
      if (metadataRequests.contains(type)) return requestType == type;
      return !metadataRequests.contains(requestType);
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

  Future<_SentRequest> nextRequest(String type, {int afterIndex = 0}) async {
    for (var attempt = 0; attempt < 100; attempt++) {
      final matches = native.sent
          .skip(afterIndex)
          .where((request) => request.body['@type'] == type);
      if (matches.isNotEmpty) return matches.first;
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    fail('Timed out waiting for TDLib request $type');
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
    'enables TDLib notification grouping after account authorization',
    () async {
      final harness = _Harness();
      await harness.start();
      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {'@type': 'authorizationStateReady'},
      });
      final request = await harness.requestAt(0, 'setOption');
      expect(request.body['name'], 'notification_group_count_max');
      expect(request.body['value'], {
        '@type': 'optionValueInteger',
        'value': 25,
      });
      harness.respond(request, {'@type': 'ok'});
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
    'switches from QR authorization to phone on the same TDLib client',
    () async {
      final harness = _Harness();
      await harness.start();
      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {
          '@type': 'authorizationStateWaitOtherDeviceConfirmation',
          'link': 'tg://login?token=same-client',
        },
      });
      await _waitForState<TelegramAuthorizationWaitOtherDevice>(harness.client);

      final phoneFuture = harness.client.submitPhoneNumber('+628123456789');
      final logout = await harness.requestAt(0, 'logOut');
      harness.respond(logout, {'@type': 'ok'});
      harness.update({
        '@type': 'updateAuthorizationState',
        'authorization_state': {'@type': 'authorizationStateClosed'},
      });
      await _waitForState<TelegramAuthorizationClosed>(harness.client);

      final phone = await harness.requestAt(1, 'setAuthenticationPhoneNumber');
      expect(phone.body['phone_number'], '+628123456789');
      expect(phone.body['settings'], isNull);
      harness.respond(phone, {'@type': 'ok'});
      await phoneFuture;
      await harness.close();
    },
  );

  test('event stream maps synchronized text and live photo updates', () async {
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
    harness.update({
      '@type': 'updateNewMessage',
      'message': _photoMessage(id: 12, isFromOffline: false),
    });
    await _waitUntil(() => messages.length == 3);

    expect(messages[0].delivery, TelegramUpdateDelivery.synchronized);
    expect(messages[0].dateUnixSeconds, 1700000000);
    expect(messages[1].delivery, TelegramUpdateDelivery.live);
    expect(messages[1].text, 'hello 11');
    expect(messages[2].delivery, TelegramUpdateDelivery.live);
    expect(messages[2].text, 'photo caption');
    expect(messages[2].media?.kind, TelegramMediaKind.photo);
    expect(messages[2].media?.fileId, 712);
    expect(messages[2].media?.fileSize, 4096);
    await subscription.cancel();
    await harness.close();
  });

  test('maps Telegram contact and location messages', () async {
    final harness = _Harness();
    await harness.start();
    final messages = <TelegramMessageUpdate>[];
    final subscription = harness.client.updates
        .where((update) => update is TelegramMessageUpdate)
        .cast<TelegramMessageUpdate>()
        .listen(messages.add);

    harness.update({
      '@type': 'updateNewMessage',
      'message': {
        ..._textMessage(id: 21, isFromOffline: false),
        'content': {
          '@type': 'messageContact',
          'contact': {
            '@type': 'contact',
            'phone_number': '+628123456789',
            'first_name': 'Ada',
            'last_name': 'Lovelace',
            'user_id': 42,
          },
        },
      },
    });
    harness.update({
      '@type': 'updateNewMessage',
      'message': {
        ..._textMessage(id: 22, isFromOffline: false),
        'content': {
          '@type': 'messageLocation',
          'location': {
            '@type': 'location',
            'latitude': -6.2,
            'longitude': 106.8,
            'horizontal_accuracy': 0,
          },
        },
      },
    });
    harness.update({
      '@type': 'updateNewMessage',
      'message': {
        ..._textMessage(id: 23, isFromOffline: false),
        'content': {
          '@type': 'messageLiveLocation',
          'location': {
            '@type': 'liveLocation',
            'latitude': -6.21,
            'longitude': 106.81,
            'horizontal_accuracy': 0,
            'heading': 0,
            'proximity_alert_radius': 0,
          },
          'expires_in': 300,
        },
      },
    });
    harness.update({
      '@type': 'updateNewMessage',
      'message': {
        ..._textMessage(id: 26, isFromOffline: false),
        'content': {
          '@type': 'messageVenue',
          'venue': {
            '@type': 'venue',
            'location': {
              '@type': 'location',
              'latitude': -6.22,
              'longitude': 106.82,
              'horizontal_accuracy': 0,
            },
            'title': 'Crossgram Cafe',
            'address': 'Jakarta',
            'provider': 'test',
            'id': 'venue-1',
            'type': 'cafe',
          },
        },
      },
    });

    await _waitUntil(() => messages.length == 4);
    expect(messages[0].media?.kind, TelegramMediaKind.contact);
    expect(messages[0].media?.contactName, 'Ada Lovelace');
    expect(messages[0].media?.contactPhoneNumber, '+628123456789');
    expect(messages[1].media?.kind, TelegramMediaKind.location);
    expect(messages[1].media?.latitude, -6.2);
    expect(messages[1].media?.longitude, 106.8);
    expect(messages[2].media?.kind, TelegramMediaKind.location);
    expect(messages[2].media?.latitude, -6.21);
    expect(messages[2].media?.longitude, 106.81);
    expect(messages[2].media?.isLiveLocation, isTrue);
    expect(messages[2].media?.locationExpiresIn, 300);
    expect(messages[3].media?.kind, TelegramMediaKind.location);
    expect(messages[3].media?.locationTitle, 'Crossgram Cafe');
    expect(messages[3].media?.locationAddress, 'Jakarta');

    await subscription.cancel();
    await harness.close();
  });

  test(
    'maps Telegram animated emoji and dice messages to visible content',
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
        'message': {
          ..._textMessage(id: 24, isFromOffline: false),
          'content': {
            '@type': 'messageAnimatedEmoji',
            'animated_emoji': {'@type': 'animatedEmoji'},
            'emoji': '🎉',
          },
        },
      });
      harness.update({
        '@type': 'updateNewMessage',
        'message': {
          ..._textMessage(id: 25, isFromOffline: false),
          'content': {
            '@type': 'messageDice',
            'initial_state': {'@type': 'diceStickers'},
            'final_state': {'@type': 'diceStickers'},
            'emoji': '🎲',
            'value': 4,
            'success_animation_frame_number': 0,
          },
        },
      });

      await _waitUntil(() => messages.length == 2);
      expect(messages[0].text, '🎉');
      expect(messages[1].text, '🎲 4');
      expect(messages[0].unsupportedContentType, isNull);
      expect(messages[1].unsupportedContentType, isNull);

      await subscription.cancel();
      await harness.close();
    },
  );

  test('maps Telegram game and invoice messages to visible content', () async {
    final harness = _Harness();
    await harness.start();
    final messages = <TelegramMessageUpdate>[];
    final subscription = harness.client.updates
        .where((update) => update is TelegramMessageUpdate)
        .cast<TelegramMessageUpdate>()
        .listen(messages.add);

    harness.update({
      '@type': 'updateNewMessage',
      'message': {
        ..._textMessage(id: 27, isFromOffline: false),
        'content': {
          '@type': 'messageGame',
          'game': {
            '@type': 'game',
            'id': 7,
            'short_name': 'crossgram',
            'title': 'Crossgram Game',
            'text': 'Play',
            'description': 'A test game',
            'photo': null,
            'animation': null,
          },
        },
      },
    });
    harness.update({
      '@type': 'updateNewMessage',
      'message': {
        ..._textMessage(id: 28, isFromOffline: false),
        'content': {
          '@type': 'messageInvoice',
          'product_info': {
            '@type': 'productInfo',
            'title': 'Premium item',
            'description': 'One month',
            'photo': null,
            'currency': 'USD',
            'price': 500,
          },
          'currency': 'USD',
          'total_amount': 500,
          'start_parameter': '',
          'is_test': true,
          'need_shipping_address': false,
          'receipt_message_id': 0,
          'paid_media': null,
          'paid_media_caption': null,
        },
      },
    });

    await _waitUntil(() => messages.length == 2);
    expect(messages[0].text, 'Crossgram Game\nA test game');
    expect(messages[1].text, 'Premium item\nOne month\n500 USD');
    expect(messages[1].media?.invoiceTitle, 'Premium item');
    expect(messages[1].media?.invoiceDescription, 'One month');
    expect(messages[1].media?.invoiceCurrency, 'USD');
    expect(messages[1].media?.invoiceTotalAmount, 500);
    expect(
      messages.every((message) => message.unsupportedContentType == null),
      isTrue,
    );

    await subscription.cancel();
    await harness.close();
  });

  test('maps Telegram story, call, and expired media content', () async {
    final harness = _Harness();
    await harness.start();
    final messages = <TelegramMessageUpdate>[];
    final subscription = harness.client.updates
        .where((update) => update is TelegramMessageUpdate)
        .cast<TelegramMessageUpdate>()
        .listen(messages.add);

    final contents = <Map<String, dynamic>>[
      {
        '@type': 'messageStory',
        'story_poster_chat_id': 55,
        'story_id': 9,
        'via_mention': false,
      },
      {
        '@type': 'messageCall',
        'unique_id': 1,
        'is_video': true,
        'discard_reason': null,
        'duration': 12,
      },
      {'@type': 'messageExpiredPhoto'},
      {
        '@type': 'messagePaidMedia',
        'star_count': 25,
        'media': [
          {'@type': 'paidMediaPreview'},
        ],
        'caption': {
          '@type': 'formattedText',
          'text': 'Premium preview',
          'entities': <Object?>[],
        },
        'show_caption_above_media': false,
      },
      {
        '@type': 'messageWebAppDataReceived',
        'button_text': 'Open app',
        'data': 'ok',
      },
      {
        '@type': 'messageChecklist',
        'list': {
          '@type': 'checklist',
          'title': {
            '@type': 'formattedText',
            'text': 'Release checklist',
            'entities': <Object?>[],
          },
          'tasks': [
            {
              '@type': 'checklistTask',
              'id': 1,
              'text': {
                '@type': 'formattedText',
                'text': 'Ship UI',
                'entities': <Object?>[],
              },
              'completed_by': null,
              'completion_date': 0,
            },
          ],
          'others_can_add_tasks': false,
          'can_add_tasks': false,
          'others_can_mark_tasks_as_done': true,
          'can_mark_tasks_as_done': true,
        },
      },
      {'@type': 'messageChatChangeTitle', 'title': 'Crossgram QA'},
      {
        '@type': 'messageForumTopicCreated',
        'name': 'Release discussion',
        'is_name_implicit': false,
        'icon': null,
      },
    ];
    for (var index = 0; index < contents.length; index++) {
      harness.update({
        '@type': 'updateNewMessage',
        'message': {
          ..._textMessage(id: 30 + index, isFromOffline: false),
          'content': contents[index],
          'message_thread_id': index == 7 ? 42 : 0,
        },
      });
    }

    await _waitUntil(() => messages.length == 8);
    expect(messages[0].text, 'Story #9');
    expect(messages[1].text, 'Video call · 12s');
    expect(messages[1].serviceMessage?.kind, TelegramServiceMessageKind.call);
    expect(messages[1].serviceMessage?.text, 'Video call · 12s');
    expect(messages[2].text, 'Photo expired');
    expect(messages[3].text, 'Paid media · 1 item(s)\nPremium preview');
    expect(messages[3].media?.paidMediaCount, 1);
    expect(messages[4].text, 'Web App · Open app');
    expect(messages[5].text, 'Release checklist\n☐ Ship UI');
    expect(messages[6].text, 'Chat title: Crossgram QA');
    expect(messages[7].text, 'Topic: Release discussion');
    expect(messages[7].messageThreadId, 42);
    expect(messages[6].serviceMessage?.text, 'Chat title: Crossgram QA');
    expect(messages[7].serviceMessage?.text, 'Topic: Release discussion');
    expect(
      messages.every((message) => message.unsupportedContentType == null),
      isTrue,
    );

    await subscription.cancel();
    await harness.close();
  });

  test(
    'maps Telegram service messages without treating them as unsupported',
    () async {
      final harness = _Harness();
      await harness.start();
      final messages = <TelegramMessageUpdate>[];
      final subscription = harness.client.updates
          .where((update) => update is TelegramMessageUpdate)
          .cast<TelegramMessageUpdate>()
          .listen(messages.add);

      const serviceTypes = [
        'messageChatJoinByRequest',
        'messageScreenshotTaken',
        'messageContactRegistered',
        'messageAutoDeleteTimerChanged',
        'messageChatSetTheme',
      ];
      for (var index = 0; index < serviceTypes.length; index++) {
        harness.update({
          '@type': 'updateNewMessage',
          'message': {
            ..._textMessage(id: 50 + index, isFromOffline: false),
            'content': {'@type': serviceTypes[index]},
          },
        });
      }

      await _waitUntil(() => messages.length == serviceTypes.length);
      expect(messages.map((message) => message.serviceMessage?.kind), [
        TelegramServiceMessageKind.joinedByRequest,
        TelegramServiceMessageKind.screenshotTaken,
        TelegramServiceMessageKind.contactRegistered,
        TelegramServiceMessageKind.chatEvent,
        TelegramServiceMessageKind.chatEvent,
      ]);
      expect(messages[0].serviceMessage?.text, 'Joined the chat request');
      expect(messages[1].serviceMessage?.text, 'A screenshot was taken');
      expect(messages[2].serviceMessage?.text, 'Contact joined Telegram');
      expect(messages[3].serviceMessage?.text, 'Auto-delete timer changed');
      expect(messages[4].serviceMessage?.text, 'Chat theme changed');
      expect(
        messages.every((message) => message.unsupportedContentType == null),
        isTrue,
      );

      await subscription.cancel();
      await harness.close();
    },
  );

  test('keeps modern gift and giveaway content visible', () async {
    final harness = _Harness();
    await harness.start();
    final messages = <TelegramMessageUpdate>[];
    final subscription = harness.client.updates
        .where((update) => update is TelegramMessageUpdate)
        .cast<TelegramMessageUpdate>()
        .listen(messages.add);
    const contentTypes = [
      'messageGift',
      'messageGiveaway',
      'messagePaymentSuccessful',
      'messageSuggestedPostApproved',
    ];
    for (var index = 0; index < contentTypes.length; index++) {
      harness.update({
        '@type': 'updateNewMessage',
        'message': {
          ..._textMessage(id: 80 + index, isFromOffline: false),
          'content': {'@type': contentTypes[index]},
        },
      });
    }

    await _waitUntil(() => messages.length == contentTypes.length);
    expect(messages.map((message) => message.text), [
      'Gift received',
      'Giveaway',
      'Payment successful',
      'Suggested post updated',
    ]);
    expect(
      messages.every((message) => message.unsupportedContentType == null),
      isTrue,
    );
    await subscription.cancel();
    await harness.close();
  });

  test('maps newer Telegram service events to service bubbles', () async {
    final harness = _Harness();
    await harness.start();
    final messages = <TelegramMessageUpdate>[];
    final subscription = harness.client.updates
        .where((update) => update is TelegramMessageUpdate)
        .cast<TelegramMessageUpdate>()
        .listen(messages.add);
    const contentTypes = [
      'messageForumTopicIsClosedToggled',
      'messageChecklistTasksDone',
      'messageChatBoost',
      'messagePaidMessagesRefunded',
    ];
    for (var index = 0; index < contentTypes.length; index++) {
      harness.update({
        '@type': 'updateNewMessage',
        'message': {
          ..._textMessage(id: 90 + index, isFromOffline: false),
          'content': {'@type': contentTypes[index]},
        },
      });
    }
    await _waitUntil(() => messages.length == contentTypes.length);
    expect(messages.map((message) => message.serviceMessage?.text), [
      'Forum topic status changed',
      'Checklist tasks completed',
      'Chat boosted',
      'Paid messages refunded',
    ]);
    expect(
      messages.every((message) => message.unsupportedContentType == null),
      isTrue,
    );
    await subscription.cancel();
    await harness.close();
  });

  test('loads forum topics using the TDLib topic-list contract', () async {
    final harness = _Harness();
    await harness.start();

    final topicsFuture = harness.client.loadForumTopics(
      chatId: const ChatId(55),
      limit: 20,
    );
    final request = await harness.nextRequest('getForumTopics');
    expect(request.body['chat_id'], 55);
    expect(request.body['query'], '');
    expect(request.body['offset_date'], 0);
    expect(request.body['offset_message_id'], 0);
    expect(request.body['offset_forum_topic_id'], 0);
    expect(request.body['limit'], 20);
    harness.respond(request, {
      '@type': 'forumTopics',
      'total_count': 1,
      'topics': [
        {
          '@type': 'forumTopic',
          'info': {
            '@type': 'forumTopicInfo',
            'message_thread_id': 42,
            'name': 'Release discussion',
            'is_general': false,
            'is_closed': true,
            'is_hidden': false,
            'icon': {
              '@type': 'forumTopicIcon',
              'color': 123,
              'custom_emoji_id': '777',
            },
          },
          'is_pinned': true,
          'unread_count': 3,
        },
      ],
    });

    final topics = await topicsFuture;
    expect(topics, hasLength(1));
    expect(topics.single.messageThreadId, 42);
    expect(topics.single.name, 'Release discussion');
    expect(topics.single.isClosed, isTrue);
    expect(topics.single.isPinned, isTrue);
    expect(topics.single.unreadCount, 3);
    expect(topics.single.iconCustomEmojiId, '777');
    await harness.close();
  });

  test('loads selected forum topic history through TDLib', () async {
    final harness = _Harness();
    await harness.start();
    final historyFuture = harness.client.loadForumTopicHistory(
      chatId: const ChatId(55),
      messageThreadId: 42,
      limit: 50,
    );
    final request = await harness.nextRequest('getForumTopicHistory');
    expect(request.body['chat_id'], 55);
    expect(request.body['message_thread_id'], 42);
    expect(request.body['from_message_id'], 0);
    expect(request.body['offset'], 0);
    expect(request.body['limit'], 50);
    harness.respond(request, {
      '@type': 'messages',
      'total_count': 1,
      'messages': [
        {
          ..._textMessage(id: 801, isFromOffline: true),
          'message_thread_id': 42,
          'content': {
            '@type': 'messageText',
            'text': {
              '@type': 'formattedText',
              'text': 'Topic message',
              'entities': <Object?>[],
            },
          },
        },
      ],
    });

    final history = await historyFuture;
    expect(history, hasLength(1));
    expect(history.single.messageId, 801);
    expect(history.single.text, 'Topic message');
    expect(history.single.messageThreadId, 42);
    await harness.close();
  });

  test(
    'maps Telegram sticker messages and sends sticker input content',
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
        'message': {
          ..._textMessage(id: 91, isFromOffline: false),
          'content': {
            '@type': 'messageSticker',
            'sticker': {
              '@type': 'sticker',
              'id': 501,
              'set_id': 601,
              'width': 512,
              'height': 512,
              'emoji': '🙂',
              'is_animated': false,
              'is_video': false,
              'sticker': {
                '@type': 'file',
                'id': 701,
                'size': 100,
                'local': {'is_downloading_completed': false},
              },
            },
          },
        },
      });
      await _waitUntil(() => messages.length == 1);
      expect(messages.single.messageId, 91);
      expect(messages.single.media?.kind, TelegramMediaKind.sticker);
      expect(messages.single.media?.fileId, 701);
      expect(messages.single.media?.stickerSetId, 601);

      final sending = harness.client.sendSticker(
        chatId: const ChatId(55),
        sticker: const TelegramSticker(
          id: 501,
          setId: 601,
          emoji: '🙂',
          width: 512,
          height: 512,
          fileId: 701,
        ),
        idempotencyKey: 'sticker-test',
      );
      final request = await harness.nextRequest('sendMessage');
      expect(
        request.body['input_message_content']['@type'],
        'inputMessageSticker',
      );
      expect(request.body['input_message_content']['sticker']['id'], 701);
      harness.respond(request, _textMessage(id: 92, isFromOffline: false));
      expect((await sending).messageId, 92);

      await subscription.cancel();
      await harness.close();
    },
  );

  test('sends Telegram contact and location input content', () async {
    final harness = _Harness();
    await harness.start();

    final contactFuture = harness.client.sendContact(
      chatId: const ChatId(55),
      contact: const TelegramContactDraft(
        firstName: 'Ada',
        lastName: 'Lovelace',
        phoneNumber: '+628123456789',
        userId: 321,
      ),
      idempotencyKey: 'contact-test',
    );
    final contactRequest = await harness.nextRequest('sendMessage');
    final contactContent =
        contactRequest.body['input_message_content'] as Map<String, dynamic>;
    expect(contactContent['@type'], 'inputMessageContact');
    expect(contactContent['contact']['first_name'], 'Ada');
    expect(contactContent['contact']['user_id'], 321);
    harness.respond(contactRequest, _textMessage(id: 93, isFromOffline: false));
    expect((await contactFuture).messageId, 93);

    final locationAfterIndex = harness.native.sent.length;
    final locationFuture = harness.client.sendLocation(
      chatId: const ChatId(55),
      location: const TelegramLocationDraft(
        latitude: -6.2,
        longitude: 106.8,
        horizontalAccuracy: 12.5,
        livePeriod: 900,
      ),
      idempotencyKey: 'location-test',
    );
    final locationRequest = await harness.nextRequest(
      'sendMessage',
      afterIndex: locationAfterIndex,
    );
    final locationContent =
        locationRequest.body['input_message_content'] as Map<String, dynamic>;
    expect(locationContent['@type'], 'inputMessageLocation');
    expect(locationContent['location']['latitude'], -6.2);
    expect(locationContent['location']['longitude'], 106.8);
    expect(locationContent['location']['horizontal_accuracy'], 12.5);
    expect(locationContent['location']['live_period'], 900);
    harness.respond(
      locationRequest,
      _textMessage(id: 94, isFromOffline: false),
    );
    expect((await locationFuture).messageId, 94);

    await harness.close();
  });

  test('loads installed sticker sets and custom emoji documents', () async {
    final harness = _Harness();
    await harness.start();

    final setsFuture = harness.client.loadInstalledStickerSets();
    final setsRequest = await harness.nextRequest('getInstalledStickerSets');
    harness.respond(setsRequest, {
      '@type': 'stickerSets',
      'total_count': 1,
      'sets': [
        {
          'id': 601,
          'title': 'Test set',
          'short_name': 'test',
          'is_installed': true,
        },
      ],
      'sticker_set_ids': [601],
    });
    final setRequest = await harness.nextRequest('getStickerSet');
    harness.respond(setRequest, {
      '@type': 'stickerSet',
      'id': 601,
      'title': 'Test set',
      'short_name': 'test',
      'is_installed': true,
      'stickers': [
        {
          'id': 501,
          'set_id': 601,
          'width': 512,
          'height': 512,
          'emoji': '🙂',
          'sticker': {'@type': 'file', 'id': 701},
        },
      ],
    });
    final sets = await setsFuture;
    expect(sets.single.id, 601);
    expect(sets.single.stickers.single.fileId, 701);

    final customFuture = harness.client.loadCustomEmojiStickers(['9001']);
    final customRequest = await harness.nextRequest('getCustomEmojiStickers');
    expect(customRequest.body['custom_emoji_ids'], ['9001']);
    harness.respond(customRequest, {
      '@type': 'stickers',
      'stickers': [
        {
          'id': 801,
          'custom_emoji_id': '9001',
          'width': 100,
          'height': 100,
          'emoji': '✨',
          'sticker': {'@type': 'file', 'id': 802},
        },
      ],
    });
    expect((await customFuture).single.customEmojiId, '9001');
    await harness.close();
  });

  test('loads greeting stickers and emits greeting sticker updates', () async {
    final harness = _Harness();
    await harness.start();

    final greetingFuture = harness.client.loadGreetingSticker();
    final request = await harness.nextRequest('getGreetingStickers');
    expect(request.body['@type'], 'getGreetingStickers');
    harness.respond(request, {
      '@type': 'stickers',
      'stickers': [
        {
          'id': 901,
          'set_id': 902,
          'width': 512,
          'height': 512,
          'emoji': '👋',
          'sticker': {'@type': 'file', 'id': 903},
        },
      ],
    });
    expect((await greetingFuture)?.fileId, 903);

    final updates = <TelegramGreetingStickerUpdate>[];
    final subscription = harness.client.updates.listen((update) {
      if (update is TelegramGreetingStickerUpdate) updates.add(update);
    });
    harness.update({
      '@type': 'updateGreetingSticker',
      'sticker': {
        'id': 904,
        'set_id': 905,
        'width': 512,
        'height': 512,
        'emoji': '🙂',
        'sticker': {'@type': 'file', 'id': 906},
      },
    });
    await _waitUntil(() => updates.length == 1);
    expect(updates.single.sticker.fileId, 906);
    await subscription.cancel();
    await harness.close();
  });

  test(
    'group sender is resolved from TDLib user and profile updates',
    () async {
      final harness = _Harness();
      await harness.start();
      final messages = <TelegramMessageUpdate>[];
      final names = <TelegramSenderNameUpdate>[];
      final subscription = harness.client.updates.listen((update) {
        if (update is TelegramMessageUpdate) messages.add(update);
        if (update is TelegramSenderNameUpdate) names.add(update);
      });

      harness.update({
        '@type': 'updateNewMessage',
        'message': {
          ..._textMessage(id: 92, isFromOffline: false),
          'sender_id': {'@type': 'messageSenderUser', 'user_id': 9001},
        },
      });
      await _waitUntil(() => messages.length == 1);
      expect(messages.single.sender?.kind, TelegramSenderKind.user);
      expect(messages.single.sender?.id, 9001);
      expect(messages.single.sender?.displayName, isNull);

      final lookup = await harness.requestAt(0, 'getUser');
      expect(lookup.body['user_id'], 9001);
      harness.respond(lookup, {
        '@type': 'user',
        'id': 9001,
        'first_name': 'QA',
        'last_name': 'Sender',
      });
      await _waitUntil(() => names.length == 1);
      expect(names.single.displayName, 'QA Sender');

      harness.update({
        '@type': 'updateUser',
        'user': {
          '@type': 'user',
          'id': 9001,
          'first_name': 'Updated',
          'last_name': 'Sender',
        },
      });
      await _waitUntil(() => names.length == 2);
      expect(names.last.displayName, 'Updated Sender');

      await subscription.cancel();
      await harness.close();
    },
  );

  test(
    'loads an internal supergroup profile directly from its chat id',
    () async {
      final harness = _Harness();
      await harness.start();

      final profileFuture = harness.client.getPeerProfile(chatId: -303);
      final getChat = await harness.nextRequest('getChat');
      expect(getChat.body['chat_id'], -303);
      harness.respond(getChat, {
        '@type': 'chat',
        'id': -303,
        'title': 'Private Community',
        'type': {
          '@type': 'chatTypeSupergroup',
          'supergroup_id': 303,
          'is_channel': false,
        },
      });

      final getSupergroup = await harness.nextRequest('getSupergroup');
      expect(getSupergroup.body['supergroup_id'], 303);
      harness.respond(getSupergroup, {
        '@type': 'supergroup',
        'id': 303,
        'member_count': 84,
        'usernames': {'@type': 'usernames', 'active_usernames': <String>[]},
      });

      final getFullInfo = await harness.nextRequest('getSupergroupFullInfo');
      expect(getFullInfo.body['supergroup_id'], 303);
      harness.respond(getFullInfo, {
        '@type': 'supergroupFullInfo',
        'description': 'Members-only product discussion.',
        'member_count': 84,
      });

      final profile = await profileFuture;
      expect(profile.peerId, -303);
      expect(profile.title, 'Private Community');
      expect(profile.kind, TelegramPeerProfileKind.supergroup);
      expect(profile.username, isNull);
      expect(profile.memberCount, 84);
      expect(profile.description, 'Members-only product discussion.');
      await harness.close();
    },
  );

  test(
    'history resolves chat sender names before returning the page',
    () async {
      final harness = _Harness();
      await harness.start();
      final future = harness.client.loadHistory(
        chatId: const ChatId(55),
        limit: 20,
      );
      final history = await harness.requestAt(0, 'getChatHistory');
      harness.respond(history, {
        '@type': 'messages',
        'total_count': 1,
        'messages': [
          {
            ..._textMessage(id: 93, isFromOffline: true),
            'sender_id': {'@type': 'messageSenderChat', 'chat_id': -8001},
          },
        ],
      });
      final lookup = await harness.requestAt(1, 'getChat');
      expect(lookup.body['chat_id'], -8001);
      harness.respond(lookup, {
        '@type': 'chat',
        'id': -8001,
        'title': 'Anonymous Admin',
      });
      final messages = await future;
      expect(messages, hasLength(1));
      expect(messages.single.sender?.kind, TelegramSenderKind.chat);
      expect(messages.single.sender?.displayName, 'Anonymous Admin');
      await harness.close();
    },
  );

  test('loads main and archived chat types and maps last activity', () async {
    final harness = _Harness();
    await harness.start();

    final resultFuture = harness.client.loadChats(limit: 20);
    final load = await harness.requestAt(0, 'loadChats');
    expect(load.body['chat_list']['@type'], 'chatListMain');
    harness.respond(load, {'@type': 'ok'});
    final list = await harness.requestAt(1, 'getChats');
    harness.respond(list, {
      '@type': 'chats',
      'total_count': 4,
      'chat_ids': [101, -202, -303, -404],
    });
    final privateChat = await harness.requestAt(2, 'getChat');
    harness.respond(privateChat, {
      '@type': 'chat',
      'id': 101,
      'title': 'Private user',
      'type': {'@type': 'chatTypePrivate', 'user_id': 77},
      'last_message': {
        'id': 321,
        'date': 1700000000,
        'content': {
          '@type': 'messageText',
          'text': {'@type': 'formattedText', 'text': 'Cached preview'},
        },
      },
      'photo': {
        '@type': 'chatPhotoInfo',
        'small': _file(id: 600, size: 256),
        'big': _file(id: 601, size: 2048),
      },
    });
    final groupChat = await harness.requestAt(3, 'getChat');
    harness.respond(groupChat, {
      '@type': 'chat',
      'id': -202,
      'title': 'Group',
      'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 88},
      'last_message': null,
    });

    final supergroupChat = await harness.requestAt(4, 'getChat');
    harness.respond(supergroupChat, {
      '@type': 'chat',
      'id': -303,
      'title': 'Supergroup',
      'type': {
        '@type': 'chatTypeSupergroup',
        'supergroup_id': 89,
        'is_channel': false,
      },
      'last_message': null,
    });
    final channelChat = await harness.requestAt(5, 'getChat');
    harness.respond(channelChat, {
      '@type': 'chat',
      'id': -404,
      'title': 'Channel',
      'type': {
        '@type': 'chatTypeSupergroup',
        'supergroup_id': 90,
        'is_channel': true,
      },
      'last_message': null,
    });
    final loadArchive = await harness.requestAt(6, 'loadChats');
    expect(loadArchive.body['chat_list']['@type'], 'chatListArchive');
    harness.respond(loadArchive, {'@type': 'ok'});
    final archiveList = await harness.requestAt(7, 'getChats');
    expect(archiveList.body['chat_list']['@type'], 'chatListArchive');
    harness.respond(archiveList, {
      '@type': 'chats',
      'total_count': 1,
      'chat_ids': [-505],
    });
    final archivedChat = await harness.requestAt(8, 'getChat');
    harness.respond(archivedChat, {
      '@type': 'chat',
      'id': -505,
      'title': 'Archived group',
      'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 91},
      'last_message': null,
    });

    final result = await resultFuture;
    expect(result, hasLength(5));
    expect(result[0].chatId, const ChatId(101));
    expect(result[0].title, 'Private user');
    expect(result[0].lastActivityUnixMilliseconds, 1700000000000);
    expect(result[0].lastMessageId, 321);
    expect(result[0].lastMessageText, 'Cached preview');
    expect(result[0].avatarFileId, 600);
    expect(result.map((chat) => chat.kind), [
      TelegramChatKind.privateChat,
      TelegramChatKind.basicGroup,
      TelegramChatKind.supergroup,
      TelegramChatKind.channel,
      TelegramChatKind.basicGroup,
    ]);
    expect(result.last.isArchived, isTrue);
    expect(result.take(4).every((chat) => !chat.isArchived), isTrue);
    final avatarDownloads = harness.native.sent
        .where((request) => request.body['@type'] == 'downloadFile')
        .toList(growable: false);
    expect(avatarDownloads, hasLength(1));
    harness.respond(avatarDownloads.single, {
      '@type': 'file',
      'id': 600,
      'local': {
        'path': r'C:\tdlib\avatar.jpg',
        'can_be_downloaded': false,
        'is_downloading_completed': true,
        'is_downloading_active': false,
      },
    });
    await harness.close();
  });

  test(
    'searches known chats and applies chat-list actions through TDLib',
    () async {
      final harness = _Harness();
      await harness.start();

      final searchFuture = harness.client.searchChats('  group  ');
      final searchRequest = await harness.nextRequest('searchChats');
      expect(searchRequest.body['query'], 'group');
      expect(searchRequest.body['limit'], 100);
      harness.respond(searchRequest, {
        '@type': 'chats',
        'chat_ids': [55],
      });
      final chatRequest = await harness.nextRequest(
        'getChat',
        afterIndex: harness.native.sent.indexOf(searchRequest) + 1,
      );
      harness.respond(chatRequest, {
        '@type': 'chat',
        'id': 55,
        'title': 'A group',
        'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 9},
        'positions': [
          {
            'list': {'@type': 'chatListArchive'},
            'order': 5,
            'is_pinned': false,
          },
        ],
        'is_marked_as_unread': true,
      });
      final results = await searchFuture;
      expect(results.single.title, 'A group');
      expect(results.single.isArchived, isTrue);
      expect(results.single.isMarkedUnread, isTrue);

      var requestCount = harness.native.sent.length;
      final unarchiveFuture = harness.client.setArchived(
        chatId: const ChatId(55),
        archived: false,
      );
      final unarchive = await harness.nextRequest(
        'addChatToList',
        afterIndex: requestCount,
      );
      expect(unarchive.body['chat_list']['@type'], 'chatListMain');
      harness.respond(unarchive, {'@type': 'ok'});
      final refreshedAfterUnarchive = await harness.nextRequest(
        'getChat',
        afterIndex: harness.native.sent.indexOf(unarchive) + 1,
      );
      harness.respond(refreshedAfterUnarchive, {
        '@type': 'chat',
        'id': 55,
        'title': 'A group',
        'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 9},
        'positions': [
          {
            'list': {'@type': 'chatListMain'},
            'order': 10,
            'is_pinned': false,
          },
        ],
      });
      await unarchiveFuture;

      requestCount = harness.native.sent.length;
      final pinFuture = harness.client.setPinned(
        chatId: const ChatId(55),
        pinned: true,
      );
      final pin = await harness.nextRequest(
        'toggleChatIsPinned',
        afterIndex: requestCount,
      );
      expect(pin.body['chat_list']['@type'], 'chatListMain');
      expect(pin.body['is_pinned'], isTrue);
      harness.respond(pin, {'@type': 'ok'});
      final refreshedAfterPin = await harness.nextRequest(
        'getChat',
        afterIndex: harness.native.sent.indexOf(pin) + 1,
      );
      harness.respond(refreshedAfterPin, {
        '@type': 'chat',
        'id': 55,
        'title': 'A group',
        'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 9},
        'positions': [
          {
            'list': {'@type': 'chatListMain'},
            'order': 20,
            'is_pinned': true,
          },
        ],
      });
      await pinFuture;

      final markReadFuture = harness.client.setMarkedUnread(
        chatId: const ChatId(55),
        unread: false,
      );
      final markRead = await harness.nextRequest(
        'toggleChatIsMarkedAsUnread',
        afterIndex: harness.native.sent.length - 1,
      );
      expect(markRead.body['is_marked_as_unread'], isFalse);
      harness.respond(markRead, {'@type': 'ok'});
      final refreshedAfterRead = await harness.nextRequest(
        'getChat',
        afterIndex: harness.native.sent.indexOf(markRead) + 1,
      );
      harness.respond(refreshedAfterRead, {
        '@type': 'chat',
        'id': 55,
        'title': 'A group',
        'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 9},
        'positions': [
          {
            'list': {'@type': 'chatListMain'},
            'order': 20,
            'is_pinned': true,
          },
        ],
        'is_marked_as_unread': false,
      });
      await markReadFuture;
      await harness.close();
    },
  );

  test('applies a content filter to TDLib message search', () async {
    final harness = _Harness();
    await harness.start();
    final searchFuture = harness.client.searchMessagesPage(
      'photo',
      filter: TelegramMessageSearchFilter.photo,
      chatType: TelegramMessageSearchChatType.supergroup,
      fromDate: DateTime(2026, 1, 2),
      toDate: DateTime(2026, 1, 3),
      senderUserId: 9001,
    );
    final mainRequest = await harness.nextRequest('searchMessages');
    expect(mainRequest.body['filter'], {'@type': 'searchMessagesFilterPhoto'});
    expect(mainRequest.body['chat_type_filter'], {
      '@type': 'searchMessagesChatTypeFilterGroup',
    });
    expect(
      mainRequest.body['min_date'],
      DateTime(2026, 1, 2).toUtc().millisecondsSinceEpoch ~/ 1000,
    );
    expect(
      mainRequest.body['max_date'],
      DateTime(2026, 1, 3, 23, 59, 59).toUtc().millisecondsSinceEpoch ~/ 1000,
    );
    expect(mainRequest.body['sender_id'], {
      '@type': 'messageSenderUser',
      'user_id': 9001,
    });
    harness.respond(mainRequest, {
      '@type': 'messages',
      'messages': [],
      'next_offset': '',
    });
    final archiveRequest = await harness.nextRequest(
      'searchMessages',
      afterIndex: harness.native.sent.indexOf(mainRequest) + 1,
    );
    expect(archiveRequest.body['filter'], {
      '@type': 'searchMessagesFilterPhoto',
    });
    expect(archiveRequest.body['chat_type_filter'], {
      '@type': 'searchMessagesChatTypeFilterGroup',
    });
    expect(
      archiveRequest.body['min_date'],
      DateTime(2026, 1, 2).toUtc().millisecondsSinceEpoch ~/ 1000,
    );
    expect(
      archiveRequest.body['max_date'],
      DateTime(2026, 1, 3, 23, 59, 59).toUtc().millisecondsSinceEpoch ~/ 1000,
    );
    expect(archiveRequest.body['sender_id'], {
      '@type': 'messageSenderUser',
      'user_id': 9001,
    });
    harness.respond(archiveRequest, {
      '@type': 'messages',
      'messages': [],
      'next_offset': '',
    });
    final page = await searchFuture;
    expect(page.results, isEmpty);
    expect(page.hasMore, isFalse);
    await harness.close();
  });

  test('searches public chats through TDLib without changing local query semantics', () async {
    final harness = _Harness();
    await harness.start();
    final searchFuture = harness.client.searchPublicChats('sanova');
    final search = await harness.nextRequest('searchPublicChats');
    expect(search.body['query'], 'sanova');
    expect(search.body['limit'], 100);
    harness.respond(search, {
      '@type': 'chats',
      'chat_ids': [-701],
    });
    final chat = await harness.nextRequest('getChat');
    expect(chat.body['chat_id'], -701);
    harness.respond(chat, {
      '@type': 'chat',
      'id': -701,
      'title': 'Sanovabase Public',
      'type': {
        '@type': 'chatTypeSupergroup',
        'supergroup_id': 701,
        'is_channel': false,
      },
      'photo': null,
      'last_message': null,
      'positions': const [],
      'unread_count': 0,
      'has_protected_content': false,
    });
    final results = await searchFuture;
    expect(results.single.title, 'Sanovabase Public');
    await harness.close();
  });

  test('loads a bounded shared-media page through TDLib', () async {
    final harness = _Harness();
    await harness.start();
    final mediaFuture = harness.client.searchChatMediaPage(-701, limit: 25);
    final request = await harness.nextRequest('searchChatMessages');
    expect(request.body['chat_id'], -701);
    expect(request.body['query'], '');
    expect(request.body['from_message_id'], 0);
    expect(request.body['offset'], 0);
    expect(request.body['limit'], 25);
    expect(request.body['filter'], isNull);
    harness.respond(request, {
      '@type': 'messages',
      'messages': const [],
      'next_offset': 0,
    });
    final page = await mediaFuture;
    expect(page.messages, isEmpty);
    expect(page.hasMore, isFalse);
    await harness.close();
  });

  test('maps profile media filters to TDLib search filters', () async {
    final harness = _Harness();
    await harness.start();
    final mediaFuture = harness.client.searchChatMediaPage(
      -701,
      filter: TelegramChatMediaFilter.files,
    );
    final request = await harness.nextRequest('searchChatMessages');
    expect(request.body['filter'], {'@type': 'searchMessagesFilterDocument'});
    harness.respond(request, {
      '@type': 'messages',
      'messages': const [],
      'next_offset': 0,
    });
    expect((await mediaFuture).messages, isEmpty);
    await harness.close();
  });

  test(
    'TDLib chat metadata updates refresh archive position and unread count',
    () async {
      final harness = _Harness();
      await harness.start();
      final changed = harness.client.updates
          .where((update) => update is TelegramChatSummaryUpdate)
          .cast<TelegramChatSummaryUpdate>()
          .first;
      harness.update({'@type': 'updateChatPosition', 'chat_id': -91});
      final request = await harness.requestAt(0, 'getChat');
      expect(request.body['chat_id'], -91);
      harness.respond(request, {
        '@type': 'chat',
        'id': -91,
        'title': 'Updated group',
        'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 91},
        'unread_count': 4,
        'positions': [
          {
            '@type': 'chatPosition',
            'list': {'@type': 'chatListArchive'},
            'order': 123456,
          },
        ],
        'theme': {
          '@type': 'chatTheme',
          'name': '🌿',
          'light_settings': {
            'accent_color': 0x2AABEE,
            'outgoing_message_accent_color': 0x56B4D9,
            'background': {
              'fill': {
                '@type': 'backgroundFillGradient',
                'top_color': 0x72BE9D,
                'bottom_color': 0xF0E58A,
                'rotation_angle': 45,
              },
              'type': {'@type': 'backgroundTypeFill'},
            },
          },
        },
      });
      final summary = (await changed).summary;
      expect(summary.isArchived, isTrue);
      expect(summary.isInChatList, isTrue);
      expect(summary.listOrder, 123456);
      expect(summary.unreadCount, 4);
      expect(summary.title, 'Updated group');
      expect(summary.chatTheme?.name, '🌿');
      expect(summary.chatTheme?.light?.accentColor, 0x2AABEE);
      expect(summary.chatTheme?.light?.background?.colors, [
        0x72BE9D,
        0xF0E58A,
      ]);
      await harness.close();
    },
  );

  test('updateChatUnreadCount refreshes the projected chat summary', () async {
    final harness = _Harness();
    await harness.start();
    final changed = harness.client.updates
        .where((update) => update is TelegramChatSummaryUpdate)
        .cast<TelegramChatSummaryUpdate>()
        .first;
    harness.update({'@type': 'updateChatUnreadCount', 'chat_id': -91});
    final request = await harness.requestAt(0, 'getChat');
    harness.respond(request, {
      '@type': 'chat',
      'id': -91,
      'title': 'Unread group',
      'type': {'@type': 'chatTypeBasicGroup', 'basic_group_id': 91},
      'unread_count': 6,
      'positions': [
        {
          '@type': 'chatPosition',
          'list': {'@type': 'chatListMain'},
          'order': 50,
        },
      ],
    });
    expect((await changed).summary.unreadCount, 6);
    await harness.close();
  });

  test(
    'TDLib notification updates preserve unique notification identity',
    () async {
      final harness = _Harness();
      await harness.start();
      final incoming = harness.client.updates
          .where((update) => update is TelegramIncomingNotificationUpdate)
          .cast<TelegramIncomingNotificationUpdate>()
          .first;
      harness.update({
        '@type': 'updateNotificationGroup',
        'notification_group_id': 3,
        'chat_id': 55,
        'added_notifications': [
          {
            '@type': 'notification',
            'id': 77,
            'type': {
              '@type': 'notificationTypeNewMessage',
              'message': {'chat_id': 55},
            },
          },
        ],
        'removed_notification_ids': <Object?>[],
      });
      final notification = await incoming;
      expect(notification.notificationId, 77);

      final removed = harness.client.updates
          .where((update) => update is TelegramNotificationRemovedUpdate)
          .cast<TelegramNotificationRemovedUpdate>()
          .first;
      harness.update({
        '@type': 'updateNotificationGroup',
        'notification_group_id': 3,
        'removed_notification_ids': [77],
        'added_notifications': <Object?>[],
      });
      expect((await removed).notificationId, 77);
      await harness.close();
    },
  );

  test(
    'later chat loads expand the query until TDLib reports the end',
    () async {
      final harness = _Harness();
      await harness.start();
      final first = harness.client.loadChats(limit: 1);
      harness.respond(await harness.requestAt(0, 'loadChats'), {'@type': 'ok'});
      final mainList = await harness.requestAt(1, 'getChats');
      expect(mainList.body['limit'], 1);
      harness.respond(mainList, {
        '@type': 'chats',
        'chat_ids': [11],
      });
      harness.respond(await harness.requestAt(2, 'getChat'), {
        '@type': 'chat',
        'id': 11,
        'title': 'First',
        'type': {'@type': 'chatTypePrivate', 'user_id': 11},
      });
      harness.respond(await harness.requestAt(3, 'loadChats'), {
        '@type': 'error',
        'code': 404,
      });
      harness.respond(await harness.requestAt(4, 'getChats'), {
        '@type': 'chats',
        'chat_ids': [],
      });
      expect(await first, hasLength(1));
      expect(harness.client.hasMoreChats, isTrue);

      final second = harness.client.loadChats(limit: 1);
      harness.respond(await harness.requestAt(5, 'loadChats'), {
        '@type': 'error',
        'code': 404,
      });
      final nextList = await harness.requestAt(6, 'getChats');
      expect(nextList.body['limit'], 2);
      harness.respond(nextList, {
        '@type': 'chats',
        'chat_ids': [11, 12],
      });
      harness.respond(await harness.requestAt(7, 'getChat'), {
        '@type': 'chat',
        'id': 12,
        'title': 'Second',
        'type': {'@type': 'chatTypePrivate', 'user_id': 12},
      });
      final archivedAgain = await harness.requestAt(8, 'getChats');
      expect(archivedAgain.body['limit'], 2);
      harness.respond(archivedAgain, {'@type': 'chats', 'chat_ids': []});
      expect((await second).map((chat) => chat.chatId), [
        const ChatId(11),
        const ChatId(12),
      ]);
      expect(harness.client.hasMoreChats, isFalse);
      await harness.close();
    },
  );

  test('message action availability comes from TDLib properties', () async {
    final harness = _Harness();
    await harness.start();
    final result = harness.client.getMessageCapabilities(
      chatId: const ChatId(55),
      messageId: 123,
    );
    final request = await harness.requestAt(0, 'getMessageProperties');
    expect(request.body['chat_id'], 55);
    expect(request.body['message_id'], 123);
    harness.respond(request, {
      '@type': 'messageProperties',
      'can_be_replied': true,
      'can_be_copied': false,
      'can_be_edited': false,
      'can_be_forwarded': false,
      'can_be_deleted_only_for_self': true,
      'can_be_deleted_for_all_users': false,
      'can_be_pinned': true,
      'can_be_unpinned': false,
    });
    final capability = await result;
    expect(capability.canReply, isTrue);
    expect(capability.canCopy, isFalse);
    expect(capability.canForward, isFalse);
    expect(capability.canDeleteForSelf, isTrue);
    expect(capability.canDeleteForEveryone, isFalse);
    expect(capability.canPin, isTrue);
    expect(capability.canUnpin, isFalse);
    await harness.close();
  });

  test(
    'chat send capability uses member rights and per-media permissions',
    () async {
      final harness = _Harness();
      await harness.start();
      final future = harness.client.getChatSendCapabilities(const ChatId(-55));
      final chat = await harness.requestAt(0, 'getChat');
      harness.respond(chat, {
        '@type': 'chat',
        'id': -55,
        'type': {'@type': 'chatTypeSupergroup', 'is_channel': false},
        'permissions': {
          'can_send_basic_messages': true,
          'can_send_photos': false,
          'can_send_videos': true,
          'can_send_documents': true,
          'can_send_audios': false,
          'can_send_voice_notes': true,
        },
      });
      final me = await harness.requestAt(1, 'getMe');
      harness.respond(me, {
        '@type': 'user',
        'id': 707,
        'first_name': 'QA',
        'last_name': '',
      });
      final member = await harness.requestAt(2, 'getChatMember');
      expect(member.body['member_id'], {
        '@type': 'messageSenderUser',
        'user_id': 707,
      });
      harness.respond(member, {
        '@type': 'chatMember',
        'status': {'@type': 'chatMemberStatusMember'},
      });
      final permissions = await future;
      expect(permissions.canSendText, isTrue);
      expect(permissions.canSendPhoto, isFalse);
      expect(permissions.canSendVideo, isTrue);
      expect(permissions.canSendAudio, isFalse);
      expect(permissions.canSendVoiceNote, isTrue);
      await harness.close();
    },
  );

  test('channel administrator without post right cannot send', () async {
    final harness = _Harness();
    await harness.start();
    final future = harness.client.getChatSendCapabilities(const ChatId(-56));
    final chat = await harness.requestAt(0, 'getChat');
    harness.respond(chat, {
      '@type': 'chat',
      'id': -56,
      'type': {'@type': 'chatTypeSupergroup', 'is_channel': true},
    });
    final me = await harness.requestAt(1, 'getMe');
    harness.respond(me, {'@type': 'user', 'id': 708, 'first_name': 'QA'});
    final member = await harness.requestAt(2, 'getChatMember');
    harness.respond(member, {
      '@type': 'chatMember',
      'status': {
        '@type': 'chatMemberStatusAdministrator',
        'rights': {'can_post_messages': false},
      },
    });
    final permissions = await future;
    expect(permissions.canSendText, isFalse);
    expect(permissions.canSendAnyMedia, isFalse);
    await harness.close();
  });

  test(
    'downloads media through TDLib and emits its local file update',
    () async {
      final harness = _Harness();
      await harness.start();
      final updateFuture = harness.client.updates
          .where((update) => update is TelegramLocalFileUpdate)
          .cast<TelegramLocalFileUpdate>()
          .first;
      final downloadFuture = harness.client.downloadFile(910);
      final request = await harness.requestAt(0, 'downloadFile');
      expect(request.body['file_id'], 910);
      expect(request.body['synchronous'], isFalse);
      harness.respond(request, {
        '@type': 'file',
        'id': 910,
        'local': {
          'path': r'C:\tdlib\files\photo.jpg',
          'can_be_downloaded': false,
          'is_downloading_completed': true,
          'is_downloading_active': false,
        },
      });
      await downloadFuture;
      final update = await updateFuture;
      expect(update.fileId, 910);
      expect(update.localPath, r'C:\tdlib\files\photo.jpg');
      expect(update.isDownloadingCompleted, isTrue);
      await harness.close();
    },
  );

  test('sends selected media once through TDLib input media content', () async {
    final harness = _Harness();
    await harness.start();
    final sendFuture = harness.client.sendMedia(
      chatId: const ChatId(55),
      media: const TelegramOutgoingMedia(
        path: r'C:\Users\QA\photo.jpg',
        fileName: 'photo.jpg',
        mimeType: 'image/jpeg',
        kind: TelegramMediaKind.photo,
        caption: 'QA image',
      ),
      idempotencyKey: 'photo-send-1',
    );
    final request = await harness.requestAt(0, 'sendMessage');
    final content =
        request.body['input_message_content'] as Map<String, dynamic>;
    expect(content['@type'], 'inputMessagePhoto');
    expect(
      (content['photo'] as Map<String, dynamic>)['path'],
      r'C:\Users\QA\photo.jpg',
    );
    harness.respond(request, {
      '@type': 'message',
      'id': 456,
      'chat_id': 55,
      'sending_state': null,
    });
    final receipt = await sendFuture;
    expect(receipt.messageId, 456);
    expect(receipt.idempotencyKey, 'photo-send-1');
    expect(
      harness.native.sent.where((item) => item.body['@type'] == 'sendMessage'),
      hasLength(1),
    );
    await harness.close();
  });

  test('sends a recorded M4A using TDLib voice-note content', () async {
    final harness = _Harness();
    await harness.start();
    final sendFuture = harness.client.sendMedia(
      chatId: const ChatId(55),
      media: const TelegramOutgoingMedia(
        path: r'C:\Users\QA\voice.m4a',
        fileName: 'voice-message.m4a',
        mimeType: 'audio/mp4',
        kind: TelegramMediaKind.voiceNote,
        durationSeconds: 8,
      ),
      idempotencyKey: 'voice-note-send-1',
    );
    final request = await harness.requestAt(0, 'sendMessage');
    final content =
        request.body['input_message_content'] as Map<String, dynamic>;
    expect(content['@type'], 'inputMessageVoiceNote');
    final note = content['voice_note'] as Map<String, dynamic>;
    expect(note['@type'], 'inputVoiceNote');
    expect(
      (note['voice_note'] as Map<String, dynamic>)['path'],
      r'C:\Users\QA\voice.m4a',
    );
    expect(note['duration'], 8);
    expect(note['waveform'], '');
    harness.respond(request, {
      '@type': 'message',
      'id': 457,
      'chat_id': 55,
      'sending_state': null,
    });
    final receipt = await sendFuture;
    expect(receipt.messageId, 457);
    expect(receipt.idempotencyKey, 'voice-note-send-1');
    await harness.close();
  });

  test(
    'loads text and photo history as synchronized messages for the chat',
    () async {
      final harness = _Harness();
      await harness.start();

      final historyFuture = harness.client.loadHistory(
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
        'total_count': 4,
        'messages': [
          _photoMessage(id: 4, isFromOffline: false),
          _textMessage(id: 3, isFromOffline: false),
          {..._textMessage(id: 2, isFromOffline: false), 'chat_id': 99},
          _textMessage(id: 1, isFromOffline: true),
        ],
      });

      final messages = await historyFuture;
      expect(messages, hasLength(3));
      expect(messages.map((message) => message.messageId), [1, 3, 4]);
      expect(messages.last.media?.kind, TelegramMediaKind.photo);
      expect(messages.last.media?.fileId, 704);
      expect(messages.last.text, 'photo caption');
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
    'preserves TDLib text entities and UTF-16 ranges in message updates',
    () async {
      final harness = _Harness();
      await harness.start();
      final historyFuture = harness.client.loadHistory(
        chatId: const ChatId(55),
        limit: 10,
      );
      final history = await harness.requestAt(0, 'getChatHistory');
      harness.respond(history, {
        '@type': 'messages',
        'total_count': 1,
        'messages': [
          {
            ..._textMessage(id: 21, isFromOffline: true),
            'reply_to': {'@type': 'messageReplyToMessage', 'message_id': 9},
            'content': {
              '@type': 'messageText',
              'text': {
                '@type': 'formattedText',
                'text': 'Hi 😀 world',
                'entities': [
                  {
                    '@type': 'textEntity',
                    'offset': 6,
                    'length': 5,
                    'type': {'@type': 'textEntityTypeBold'},
                  },
                  {
                    '@type': 'textEntity',
                    'offset': 0,
                    'length': 2,
                    'type': {
                      '@type': 'textEntityTypeTextUrl',
                      'url': 'https://example.com',
                    },
                  },
                  {
                    '@type': 'textEntity',
                    'offset': 3,
                    'length': 2,
                    'type': {
                      '@type': 'textEntityTypeCustomEmoji',
                      'custom_emoji_id': 987,
                    },
                  },
                  {
                    '@type': 'textEntity',
                    'offset': 3,
                    'length': 1,
                    'type': {'@type': 'textEntityTypeItalic'},
                  },
                ],
              },
            },
          },
        ],
      });

      final message = (await historyFuture).single;
      expect(message.text, 'Hi 😀 world');
      expect(message.entities, hasLength(3));
      expect(message.entities[0].kind, TelegramTextEntityKind.bold);
      expect(message.entities[0].offset, 6);
      expect(message.entities[1].kind, TelegramTextEntityKind.textUrl);
      expect(message.entities[1].argument, 'https://example.com');
      expect(message.entities[2].kind, TelegramTextEntityKind.customEmoji);
      expect(message.entities[2].argument, '987');
      expect(message.replyToMessageId, 9);
      await harness.close();
    },
  );

  test('uses the oldest loaded message as the TDLib history cursor', () async {
    final harness = _Harness();
    await harness.start();
    final historyFuture = harness.client.loadHistory(
      chatId: const ChatId(55),
      limit: 50,
      fromMessageId: 123456,
    );
    final history = await harness.requestAt(0, 'getChatHistory');
    expect(history.body['chat_id'], 55);
    expect(history.body['from_message_id'], 123456);
    expect(history.body['limit'], 50);
    harness.respond(history, {
      '@type': 'messages',
      'total_count': 1,
      'messages': [_textMessage(id: 123456, isFromOffline: true)],
    });
    final messages = await historyFuture;
    expect(messages.map((message) => message.messageId), [123456]);
    expect(messages.single.delivery, TelegramUpdateDelivery.synchronized);
    await harness.close();
  });

  test(
    'viewMessages asks TDLib to mark opened chat messages as read',
    () async {
      final harness = _Harness();
      await harness.start();
      final viewFuture = harness.client.viewMessages(
        chatId: const ChatId(55),
        messageIds: [801, 802, 801, -1],
      );
      final request = await harness.requestAt(0, 'viewMessages');
      expect(request.body['chat_id'], 55);
      expect(request.body['message_ids'], [801, 802]);
      expect(request.body['source'], isNull);
      expect(request.body['force_read'], isTrue);
      harness.respond(request, {'@type': 'ok'});
      await viewFuture;
      await harness.close();
    },
  );

  test(
    'rejects invalid history limits and negative pagination cursors',
    () async {
      final harness = _Harness();
      await expectLater(
        harness.client.loadHistory(chatId: const ChatId(55), limit: 101),
        throwsArgumentError,
      );
      await expectLater(
        harness.client.loadHistory(
          chatId: const ChatId(55),
          limit: 20,
          fromMessageId: -1,
        ),
        throwsArgumentError,
      );
      expect(
        harness.native.sent.where(
          (item) => item.body['@type'] == 'getChatHistory',
        ),
        isEmpty,
      );
      await harness.close();
    },
  );

  test('maps video, document, audio, and voice-note history entries', () async {
    final harness = _Harness();
    await harness.start();
    final historyFuture = harness.client.loadHistory(
      chatId: const ChatId(55),
      limit: 20,
    );
    final history = await harness.requestAt(0, 'getChatHistory');
    harness.respond(history, {
      '@type': 'messages',
      'total_count': 4,
      'messages': [
        _mediaMessage(
          id: 41,
          content: {
            '@type': 'messageVideo',
            'caption': {'@type': 'formattedText', 'text': 'clip caption'},
            'video': {
              'file_name': 'clip.mp4',
              'mime_type': 'video/mp4',
              'duration': 12,
              'width': 640,
              'height': 360,
              'video': _file(id: 741, size: 12000),
            },
          },
        ),
        _mediaMessage(
          id: 42,
          content: {
            '@type': 'messageDocument',
            'caption': {'@type': 'formattedText', 'text': ''},
            'document': {
              'file_name': 'notes.pdf',
              'mime_type': 'application/pdf',
              'document': _file(id: 742, size: 2300),
            },
          },
        ),
        _mediaMessage(
          id: 43,
          content: {
            '@type': 'messageAudio',
            'caption': {'@type': 'formattedText', 'text': ''},
            'audio': {
              'file_name': 'song.mp3',
              'mime_type': 'audio/mpeg',
              'duration': 31,
              'audio': _file(id: 743, size: 5000),
            },
          },
        ),
        _mediaMessage(
          id: 44,
          content: {
            '@type': 'messageVoiceNote',
            'voice_note': {
              'mime_type': 'audio/ogg',
              'duration': 3,
              'voice': _file(id: 744, size: 1800),
            },
          },
        ),
      ],
    });

    final messages = await historyFuture;
    expect(messages, hasLength(4));
    expect(messages.map((message) => message.media?.kind), [
      TelegramMediaKind.voiceNote,
      TelegramMediaKind.audio,
      TelegramMediaKind.document,
      TelegramMediaKind.video,
    ]);
    expect(messages[3].text, 'clip caption');
    expect(messages[3].media?.fileName, 'clip.mp4');
    expect(messages[3].media?.durationSeconds, 12);
    expect(messages[2].media?.fileName, 'notes.pdf');
    expect(messages[1].media?.fileName, 'song.mp3');
    expect(messages[0].media?.durationSeconds, 3);
    expect(
      messages.every(
        (message) => message.delivery == TelegramUpdateDelivery.synchronized,
      ),
      isTrue,
    );
    await harness.close();
  });

  test(
    'send waits for authoritative success and deduplicates by key',
    () async {
      final harness = _Harness();
      await harness.start();

      final sendFuture = harness.client.sendText(
        chatId: const ChatId(55),
        text: 'translated text',
        idempotencyKey: 'send-1',
        messageThreadId: 42,
      );
      final send = await harness.requestAt(0, 'sendMessage');
      expect(send.body['topic_id'], 42);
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

  test('scheduled text uses TDLib scheduling state', () async {
    final harness = _Harness();
    await harness.start();

    final scheduleAt = DateTime.now().toUtc().add(const Duration(minutes: 10));
    final sendFuture = harness.client.sendScheduledText(
      chatId: const ChatId(55),
      text: 'send later',
      idempotencyKey: 'scheduled-1',
      scheduleAt: scheduleAt,
      messageThreadId: 42,
    );
    final send = await harness.requestAt(0, 'sendMessage');
    expect(send.body['topic_id'], 42);
    final options = send.body['options'] as Map<String, dynamic>;
    expect(options['scheduling_state'], {
      '@type': 'messageSchedulingStateSendAtDate',
      'send_date': scheduleAt.millisecondsSinceEpoch ~/ 1000,
      'repeat_period': 0,
    });
    harness.respond(send, {
      ..._textMessage(id: 900, isFromOffline: false),
      '@type': 'message',
      'sending_state': null,
    });

    expect((await sendFuture).messageId, 900);
    await harness.close();
  });

  test('loads scheduled messages through TDLib', () async {
    final harness = _Harness();
    await harness.start();

    final loadFuture = harness.client.loadScheduledMessages(
      chatId: const ChatId(55),
    );
    final request = await harness.requestAt(0, 'getChatScheduledMessages');
    expect(request.body['chat_id'], 55);
    harness.respond(request, {
      '@type': 'messages',
      'total_count': 1,
      'messages': [
        {
          ..._textMessage(id: 901, isFromOffline: false),
          'chat_id': 55,
          'scheduling_state': {
            '@type': 'messageSchedulingStateSendAtDate',
            'send_date': 1_900_000_000,
            'repeat_period': 0,
          },
        },
      ],
    });

    final scheduled = await loadFuture;
    expect(scheduled, hasLength(1));
    expect(scheduled.single.message.messageId, 901);
    expect(
      scheduled.single.scheduledAt,
      DateTime.fromMillisecondsSinceEpoch(1_900_000_000 * 1000),
    );
    expect(scheduled.single.sendWhenOnline, isFalse);
    await harness.close();
  });

  test('send-when-online uses TDLib scheduling state', () async {
    final harness = _Harness();
    await harness.start();

    final sendFuture = harness.client.sendWhenOnlineText(
      chatId: const ChatId(55),
      text: 'when you are online',
      idempotencyKey: 'online-1',
    );
    final send = await harness.requestAt(0, 'sendMessage');
    final options = send.body['options'] as Map<String, dynamic>;
    expect(options['scheduling_state'], {
      '@type': 'messageSchedulingStateSendWhenOnline',
    });
    harness.respond(send, {
      ..._textMessage(id: 902, isFromOffline: false),
      '@type': 'message',
      'sending_state': null,
    });

    expect((await sendFuture).messageId, 902);
    await harness.close();
  });

  test('silent text disables notifications in TDLib send options', () async {
    final harness = _Harness();
    await harness.start();

    final sendFuture = harness.client.sendSilentlyText(
      chatId: const ChatId(55),
      text: 'quiet message',
      idempotencyKey: 'silent-1',
    );
    final send = await harness.requestAt(0, 'sendMessage');
    final options = send.body['options'] as Map<String, dynamic>;
    expect(options['disable_notification'], isTrue);
    expect(options['scheduling_state'], isNull);
    harness.respond(send, {
      ..._textMessage(id: 903, isFromOffline: false),
      '@type': 'message',
      'sending_state': null,
    });

    expect((await sendFuture).messageId, 903);
    await harness.close();
  });

  test('cancels a scheduled message through TDLib', () async {
    final harness = _Harness();
    await harness.start();

    final cancelFuture = harness.client.cancelScheduledMessage(
      chatId: const ChatId(55),
      messageId: 903,
    );
    final request = await harness.requestAt(0, 'deleteMessages');
    expect(request.body['chat_id'], 55);
    expect(request.body['message_ids'], [903]);
    expect(request.body['revoke'], isTrue);
    harness.respond(request, {'@type': 'ok'});
    await cancelFuture;
    await harness.close();
  });

  test(
    'reply, edit, delete, and forward use the pinned TDLib JSON contract',
    () async {
      final harness = _Harness();
      await harness.start();

      final replyFuture = harness.client.replyText(
        chatId: const ChatId(55),
        replyToMessageId: 70,
        text: 'reply text',
        messageThreadId: 42,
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
      expect(reply.body['topic_id'], 42);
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

      final captionFuture = harness.client.editCaption(
        chatId: const ChatId(55),
        messageId: 701,
        caption: 'edited caption',
      );
      final captionEdit = await harness.requestAt(2, 'editMessageCaption');
      expect(captionEdit.body['chat_id'], 55);
      expect(captionEdit.body['message_id'], 701);
      expect(
        (captionEdit.body['caption'] as Map<String, dynamic>)['text'],
        'edited caption',
      );
      harness.respond(captionEdit, _textMessage(id: 701, isFromOffline: false));
      await captionFuture;

      final deleteFuture = harness.client.deleteMessage(
        chatId: const ChatId(55),
        messageId: 701,
        revoke: true,
      );
      final delete = await harness.requestAt(3, 'deleteMessages');
      expect(delete.body['message_ids'], [701]);
      expect(delete.body['revoke'], isTrue);
      harness.respond(delete, {'@type': 'ok'});
      await deleteFuture;

      final pinFuture = harness.client.setMessagePinned(
        chatId: const ChatId(55),
        messageId: 701,
        pinned: true,
      );
      final pin = await harness.requestAt(4, 'pinChatMessage');
      expect(pin.body['chat_id'], 55);
      expect(pin.body['message_id'], 701);
      expect(pin.body['disable_notification'], isFalse);
      expect(pin.body['only_for_self'], isFalse);
      harness.respond(pin, {'@type': 'ok'});
      await pinFuture;

      final unpinFuture = harness.client.setMessagePinned(
        chatId: const ChatId(55),
        messageId: 701,
        pinned: false,
      );
      final unpin = await harness.requestAt(5, 'unpinChatMessage');
      expect(unpin.body['chat_id'], 55);
      expect(unpin.body['message_id'], 701);
      harness.respond(unpin, {'@type': 'ok'});
      await unpinFuture;

      final forwardFuture = harness.client.forwardMessage(
        fromChatId: const ChatId(55),
        messageId: 702,
        toChatId: const ChatId(99),
      );
      final forward = await harness.requestAt(6, 'forwardMessages');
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

  test('maps and toggles TDLib message reactions', () async {
    final harness = _Harness();
    await harness.start();
    final updates = <TelegramUpdate>[];
    final subscription = harness.client.updates.listen(updates.add);
    harness.update({
      '@type': 'updateNewMessage',
      'message': _textMessage(id: 81, isFromOffline: false),
    });
    harness.update({
      '@type': 'updateMessageInteractionInfo',
      'chat_id': 55,
      'message_id': 81,
      'interaction_info': {
        '@type': 'messageInteractionInfo',
        'reactions': {
          '@type': 'messageInteractionInfoReactions',
          'reactions': [
            {
              '@type': 'messageReaction',
              'type': {'@type': 'reactionTypeEmoji', 'emoji': '👍'},
              'total_count': 3,
              'is_chosen': true,
            },
          ],
        },
      },
    });
    await _waitUntil(
      () => updates.whereType<TelegramMessageReactionsUpdate>().isNotEmpty,
    );
    final reactionUpdate = updates
        .whereType<TelegramMessageReactionsUpdate>()
        .single;
    expect(reactionUpdate.reactions.single.value, '👍');
    expect(reactionUpdate.reactions.single.totalCount, 3);
    expect(reactionUpdate.reactions.single.isChosen, isTrue);

    final availableFuture = harness.client.loadAvailableReactions();
    final availableRequest = await harness.nextRequest('getAvailableReactions');
    harness.respond(availableRequest, {
      '@type': 'availableReactions',
      'reactions': [
        {
          '@type': 'availableReaction',
          'type': {'@type': 'reactionTypeEmoji', 'emoji': '👍'},
        },
      ],
    });
    expect((await availableFuture).single.value, '👍');

    final setFuture = harness.client.setMessageReaction(
      chatId: const ChatId(55),
      messageId: 81,
      reaction: const TelegramAvailableReaction(
        kind: TelegramMessageReactionKind.emoji,
        value: '👍',
      ),
      selected: true,
    );
    final setRequest = await harness.nextRequest('addMessageReaction');
    expect(setRequest.body['chat_id'], 55);
    expect(setRequest.body['message_id'], 81);
    expect(setRequest.body['reaction_type'], {
      '@type': 'reactionTypeEmoji',
      'emoji': '👍',
    });
    harness.respond(setRequest, {'@type': 'ok'});
    await setFuture;
    await subscription.cancel();
    await harness.close();
  });

  test('maps TDLib pinned-message updates', () async {
    final harness = _Harness();
    await harness.start();
    final updates = <TelegramUpdate>[];
    final subscription = harness.client.updates.listen(updates.add);
    harness.update({
      '@type': 'updateMessageIsPinned',
      'chat_id': 55,
      'message_id': 81,
      'is_pinned': true,
    });
    await _waitUntil(
      () => updates.whereType<TelegramMessagePinnedUpdate>().isNotEmpty,
    );
    final pinned = updates.whereType<TelegramMessagePinnedUpdate>().single;
    expect(pinned.chatId, const ChatId(55));
    expect(pinned.messageId, 81);
    expect(pinned.isPinned, isTrue);
    await subscription.cancel();
    await harness.close();
  });

  test('maps TDLib chat activity and cancellation updates', () async {
    final harness = _Harness();
    await harness.start();
    final updates = <TelegramUpdate>[];
    final subscription = harness.client.updates.listen(updates.add);
    harness.update({
      '@type': 'updateChatAction',
      'chat_id': 55,
      'action': {'@type': 'chatActionTyping'},
    });
    harness.update({
      '@type': 'updateChatAction',
      'chat_id': 55,
      'action': {'@type': 'chatActionCancel'},
    });
    await _waitUntil(
      () => updates.whereType<TelegramChatActivityUpdate>().length == 2,
    );
    final activities = updates.whereType<TelegramChatActivityUpdate>().toList();
    expect(activities[0].activity, TelegramChatActivityKind.typing);
    expect(activities[1].activity, isNull);
    await subscription.cancel();
    await harness.close();
  });

  test('sends transient typing and cancellation chat actions', () async {
    final harness = _Harness();
    await harness.start();

    final typingFuture = harness.client.sendChatActivity(
      chatId: const ChatId(55),
      activity: TelegramChatActivityKind.typing,
    );
    final typingRequest = await harness.nextRequest('sendChatAction');
    expect(typingRequest.body['chat_id'], 55);
    expect(typingRequest.body['message_thread_id'], 0);
    expect(typingRequest.body['action'], {'@type': 'chatActionTyping'});
    harness.respond(typingRequest, {'@type': 'ok'});
    await typingFuture;

    final cancelAfterIndex = harness.native.sent.length;
    final cancelFuture = harness.client.sendChatActivity(
      chatId: const ChatId(55),
      activity: null,
    );
    final cancelRequest = await harness.nextRequest(
      'sendChatAction',
      afterIndex: cancelAfterIndex,
    );
    expect(cancelRequest.body['action'], {'@type': 'chatActionCancel'});
    harness.respond(cancelRequest, {'@type': 'ok'});
    await cancelFuture;
    await harness.close();
  });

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
      harness.update({
        '@type': 'updateChatReadInbox',
        'chat_id': 55,
        'last_read_inbox_message_id': 700,
        'unread_count': 2,
      });
      await _waitUntil(
        () =>
            updates.whereType<TelegramMessageIdentityChangedUpdate>().length ==
                1 &&
            updates.whereType<TelegramOutgoingReadUpdate>().length == 1 &&
            updates.whereType<TelegramIncomingReadUpdate>().length == 1,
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
      final incomingRead = updates
          .whereType<TelegramIncomingReadUpdate>()
          .single;
      expect(incomingRead.lastReadInboxMessageId, 700);
      expect(incomingRead.unreadCount, 2);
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

  test('sets poll answers using TDLib option positions', () async {
    final harness = _Harness();
    await harness.start();

    final answer = harness.client.setPollAnswer(
      chatId: const ChatId(55),
      messageId: 7001,
      optionIds: const [0, 2],
    );
    final request = await harness.nextRequest('setPollAnswer');
    expect(request.body['chat_id'], 55);
    expect(request.body['message_id'], 7001);
    expect(request.body['option_ids'], [0, 2]);
    harness.respond(request, {'@type': 'ok'});
    await answer;
    await harness.close();
  });

  test(
    'creates regular and quiz polls through TDLib inputMessagePoll',
    () async {
      final harness = _Harness();
      await harness.start();

      final regular = harness.client.sendPoll(
        chatId: const ChatId(55),
        question: 'Which platform?',
        options: const ['Windows', 'Android'],
        idempotencyKey: 'poll-regular',
        isAnonymous: false,
        allowsMultipleAnswers: true,
      );
      final regularRequest = await harness.nextRequest('sendMessage');
      final regularContent =
          regularRequest.body['input_message_content'] as Map<String, dynamic>;
      expect(regularContent['@type'], 'inputMessagePoll');
      expect(regularContent['question']['text'], 'Which platform?');
      expect(regularContent['options'], hasLength(2));
      expect(regularContent['options'][0]['text']['text'], 'Windows');
      expect(regularContent['is_anonymous'], isFalse);
      expect(regularContent['allows_multiple_answers'], isTrue);
      expect(regularContent['type']['@type'], 'inputPollTypeRegular');
      harness.respond(
        regularRequest,
        _textMessage(id: 7101, isFromOffline: false),
      );
      await regular;

      final sentBeforeQuiz = harness.native.sent.length;
      final quiz = harness.client.sendPoll(
        chatId: const ChatId(55),
        question: 'Pick the answer',
        options: const ['Correct', 'Wrong'],
        idempotencyKey: 'poll-quiz',
        isQuiz: true,
        correctOptionId: 0,
        explanation: 'The first option is correct.',
      );
      final quizRequest = await harness.nextRequest(
        'sendMessage',
        afterIndex: sentBeforeQuiz,
      );
      final quizContent =
          quizRequest.body['input_message_content'] as Map<String, dynamic>;
      expect(quizContent['type']['@type'], 'inputPollTypeQuiz');
      expect(quizContent['type']['correct_option_ids'], [0]);
      expect(
        quizContent['type']['explanation']['text'],
        'The first option is correct.',
      );
      harness.respond(
        quizRequest,
        _textMessage(id: 7102, isFromOffline: false),
      );
      await quiz;
      await harness.close();
    },
  );

  test('maps poll history content and live poll updates', () async {
    final harness = _Harness();
    await harness.start();
    final updates = <TelegramUpdate>[];
    final subscription = harness.client.updates.listen(updates.add);

    harness.update({
      '@type': 'updateNewMessage',
      'message': _pollMessage(id: 7001),
    });
    await _waitUntil(
      () => updates.whereType<TelegramMessageUpdate>().isNotEmpty,
    );
    final message = updates.whereType<TelegramMessageUpdate>().single;
    expect(message.poll?.question, 'Which platform?');
    expect(message.poll?.options.map((option) => option.text), [
      'Windows',
      'Android',
    ]);
    expect(message.poll?.isQuiz, isTrue);
    expect(message.poll?.correctOptionIds, [0]);
    expect(message.poll?.explanation, 'TDLib says Windows.');

    harness.update({
      '@type': 'updatePoll',
      'poll': {
        '@type': 'poll',
        'id': 42,
        'question': {
          '@type': 'formattedText',
          'text': 'Which platform?',
          'entities': [],
        },
        'options': [
          {
            '@type': 'pollOption',
            'id': '0',
            'text': {
              '@type': 'formattedText',
              'text': 'Windows',
              'entities': [],
            },
            'voter_count': 2,
            'vote_percentage': 100,
            'is_chosen': true,
            'is_being_chosen': false,
          },
        ],
        'total_voter_count': 2,
        'is_anonymous': true,
        'type': {'@type': 'pollTypeRegular', 'allow_multiple_answers': false},
        'allows_multiple_answers': false,
        'allows_revoting': true,
        'can_be_closed': false,
        'is_closed': false,
      },
    });
    await _waitUntil(() => updates.whereType<TelegramPollUpdate>().isNotEmpty);
    final pollUpdate = updates.whereType<TelegramPollUpdate>().single;
    expect(pollUpdate.poll.id, 42);
    expect(pollUpdate.poll.options.single.isChosen, isTrue);

    await subscription.cancel();
    await harness.close();
  });

  test('uses TDLib story lifecycle and photo/video upload contracts', () async {
    final harness = _Harness();
    await harness.start();

    final opening = harness.client.openStory(
      posterChatId: const ChatId(55),
      storyId: 801,
    );
    final openRequest = await harness.nextRequest('openStory');
    expect(openRequest.body['story_poster_chat_id'], 55);
    expect(openRequest.body['story_id'], 801);
    harness.respond(openRequest, {'@type': 'ok'});
    await opening;

    final posting = harness.client.postPhotoStory(
      chatId: const ChatId(55),
      filePath: r'C:\\tmp\\story.jpg',
      privacy: TelegramStoryPrivacy.everyone,
      activePeriod: 86400,
      protectContent: true,
      caption: 'Story caption',
    );
    final postRequest = await harness.nextRequest('postStory');
    expect(postRequest.body['chat_id'], 55);
    expect(postRequest.body['content']['@type'], 'inputStoryContentPhoto');
    expect(postRequest.body['content']['photo']['path'], r'C:\\tmp\\story.jpg');
    expect(
      postRequest.body['privacy_settings']['@type'],
      'storyPrivacySettingsEveryone',
    );
    expect(postRequest.body['active_period'], 86400);
    expect(postRequest.body['protect_content'], isTrue);
    harness.respond(postRequest, _story(id: 802));
    expect((await posting).storyId, 802);

    final storyRequestCount = harness.native.sent.length;
    final videoPosting = harness.client.postVideoStory(
      chatId: const ChatId(55),
      filePath: r'C:\\tmp\\story.mp4',
      durationSeconds: 12.5,
      privacy: TelegramStoryPrivacy.everyone,
      activePeriod: 86400,
      protectContent: false,
    );
    final videoRequest = await harness.nextRequest(
      'postStory',
      afterIndex: storyRequestCount,
    );
    expect(videoRequest.body['content']['@type'], 'inputStoryContentVideo');
    expect(
      videoRequest.body['content']['video']['path'],
      r'C:\\tmp\\story.mp4',
    );
    expect(videoRequest.body['content']['duration'], 12.5);
    harness.respond(videoRequest, _story(id: 803));
    expect((await videoPosting).storyId, 803);

    final closing = harness.client.closeStory(
      posterChatId: const ChatId(55),
      storyId: 802,
    );
    final closeRequest = await harness.nextRequest('closeStory');
    harness.respond(closeRequest, {'@type': 'ok'});
    await closing;
    await harness.close();
  });

  test(
    'uses Telegram invoice, Stars, and secret-chat TDLib contracts',
    () async {
      final harness = _Harness();
      await harness.start();

      final invoice = harness.client.sendInvoice(
        chatId: const ChatId(55),
        invoice: const TelegramInvoiceDraft(
          currency: 'USD',
          priceParts: [TelegramPricePart(label: 'Plan', amount: 100)],
          title: 'Plan',
          description: 'Telegram invoice',
          payload: [1, 2, 3],
        ),
      );
      final invoiceRequest = await harness.nextRequest('sendMessage');
      expect(
        invoiceRequest.body['input_message_content']['@type'],
        'inputMessageInvoice',
      );
      expect(
        invoiceRequest.body['input_message_content']['invoice']['currency'],
        'USD',
      );
      harness.respond(
        invoiceRequest,
        _textMessage(id: 8201, isFromOffline: false),
      );
      await invoice;

      final formFuture = harness.client.getPaymentForm(
        chatId: const ChatId(55),
        messageId: 8201,
      );
      final formRequest = await harness.nextRequest('getPaymentForm');
      harness.respond(formRequest, {
        '@type': 'paymentForm',
        'id': 91,
        'seller_bot_user_id': 901,
        'type': {
          '@type': 'paymentFormTypeStars',
          'star_count': 50,
          'payment_provider': {
            '@type': 'paymentProviderOther',
            'url': 'https://payments.example.test/checkout',
            'tokenize_url': '',
          },
        },
        'product_info': {
          '@type': 'productInfo',
          'title': 'Stars plan',
          'description': '',
          'photo': null,
        },
      });
      final form = await formFuture;
      expect(form.kind, 'paymentFormTypeStars');
      expect(form.starCount, 50);
      expect(form.providerUrl, 'https://payments.example.test/checkout');

      final optionsFuture = harness.client.getStarPaymentOptions();
      final optionsRequest = await harness.nextRequest('getStarPaymentOptions');
      harness.respond(optionsRequest, {
        '@type': 'starPaymentOptions',
        'options': [
          {
            '@type': 'starPaymentOption',
            'currency': 'USD',
            'amount': 99,
            'star_count': 100,
            'store_product_id': 'stars-100',
            'is_additional': false,
          },
        ],
      });
      expect((await optionsFuture).single.starCount, 100);

      final createFuture = harness.client.createNewSecretChat(userId: 901);
      final createRequest = await harness.nextRequest('createNewSecretChat');
      harness.respond(createRequest, {
        '@type': 'chat',
        'id': -77,
        'type': {
          '@type': 'chatTypeSecret',
          'secret_chat_id': 77,
          'user_id': 901,
        },
      });
      final secretRequest = await harness.nextRequest('getSecretChat');
      harness.respond(secretRequest, _secretChat(id: 77));
      expect((await createFuture).state, TelegramSecretChatState.pending);

      final ttl = harness.client.setMessageTtl(chatId: -77, seconds: 60);
      final ttlRequest = await harness.nextRequest(
        'setChatMessageAutoDeleteTime',
      );
      expect(ttlRequest.body['chat_id'], -77);
      expect(ttlRequest.body['message_auto_delete_time'], 60);
      harness.respond(ttlRequest, {'@type': 'ok'});
      await ttl;
      await harness.close();
    },
  );

  test(
    'maps inline bot buttons and uses TDLib callback/Web App contracts',
    () async {
      final harness = _Harness();
      await harness.start();
      final updates = <TelegramUpdate>[];
      final subscription = harness.client.updates.listen(updates.add);
      final message = _textMessage(id: 8001, isFromOffline: false)
        ..['sender_id'] = {'@type': 'messageSenderUser', 'user_id': 901}
        ..['reply_markup'] = {
          '@type': 'replyMarkupInlineKeyboard',
          'rows': [
            [
              {
                '@type': 'inlineKeyboardButton',
                'text': 'Open',
                'type': {
                  '@type': 'inlineKeyboardButtonTypeWebApp',
                  'url': 'https://bot.example/app',
                },
              },
            ],
          ],
        };
      harness.update({'@type': 'updateNewMessage', 'message': message});
      await _waitUntil(
        () => updates.whereType<TelegramMessageUpdate>().isNotEmpty,
      );
      final mapped = updates.whereType<TelegramMessageUpdate>().single;
      expect(mapped.replyMarkup?.rows.single.single.text, 'Open');
      expect(
        mapped.replyMarkup?.rows.single.single.kind,
        TelegramInlineButtonKind.webApp,
      );

      final answerFuture = harness.client.getCallbackQueryAnswer(
        chatId: const ChatId(55),
        messageId: 8001,
        data: const [1, 2, 3],
      );
      final answerRequest = await harness.nextRequest('getCallbackQueryAnswer');
      expect(answerRequest.body['payload'], {
        '@type': 'callbackQueryPayloadData',
        'data': 'AQID',
      });
      harness.respond(answerRequest, {
        '@type': 'callbackQueryAnswer',
        'text': 'Done',
        'show_alert': true,
        'url': '',
      });
      final answer = await answerFuture;
      expect(answer.text, 'Done');
      expect(answer.showAlert, isTrue);

      final webAppFuture = harness.client.openWebApp(
        chatId: const ChatId(55),
        botUserId: 901,
        url: 'https://bot.example/app',
      );
      final webAppRequest = await harness.nextRequest('openWebApp');
      expect(webAppRequest.body['bot_user_id'], 901);
      expect(webAppRequest.body['url'], 'https://bot.example/app');
      harness.respond(webAppRequest, {
        '@type': 'webAppInfo',
        'launch_id': 1,
        'url': {
          '@type': 'webAppUrl',
          'url': 'https://bot.example/app?tgWebAppData=redacted',
          'require_same_origin': true,
        },
      });
      expect(
        await webAppFuture,
        Uri.parse('https://bot.example/app?tgWebAppData=redacted'),
      );

      await subscription.cancel();
      await harness.close();
    },
  );

  test('maps TDLib call signaling updates without losing call id', () async {
    final harness = _Harness();
    await harness.start();
    final updates = <TelegramUpdate>[];
    final subscription = harness.client.updates.listen(updates.add);

    harness.update({
      '@type': 'updateNewCallSignalingData',
      'call_id': 73,
      'data': base64Encode(<int>[1, 2, 255]),
    });

    await _waitUntil(
      () => updates.whereType<TelegramCallSignalingUpdate>().isNotEmpty,
    );
    final signaling = updates.whereType<TelegramCallSignalingUpdate>().single;
    expect(signaling.callId, 73);
    expect(signaling.data, [1, 2, 255]);

    await subscription.cancel();
    await harness.close();
  });

  test(
    'drops malformed and oversized TDLib call signaling before publishing',
    () async {
      final harness = _Harness();
      await harness.start();
      final updates = <TelegramUpdate>[];
      final subscription = harness.client.updates.listen(updates.add);

      harness.update({
        '@type': 'updateNewCallSignalingData',
        'call_id': 73,
        'data': 'not-base64',
      });
      harness.update({
        '@type': 'updateNewCallSignalingData',
        'call_id': 73,
        'data': base64Encode(List<int>.filled(65537, 1)),
      });

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(updates.whereType<TelegramCallSignalingUpdate>(), isEmpty);

      await subscription.cancel();
      await harness.close();
    },
  );

  test(
    'rejects oversized outbound signaling before creating a backend request',
    () async {
      final harness = _Harness();

      await expectLater(
        harness.client.sendCallSignalingData(
          callId: 73,
          data: List<int>.filled(65537, 1),
        ),
        throwsArgumentError,
      );
      expect(
        harness.native.sent.where(
          (item) => item.body['@type'] == 'sendCallSignalingData',
        ),
        isEmpty,
      );

      await harness.close();
    },
  );

  test('loads and saves chat drafts through TDLib', () async {
    final harness = _Harness();
    await harness.start();

    final loadFuture = harness.client.loadChatDraft(chatId: const ChatId(55));
    final getChat = await harness.nextRequest('getChat');
    harness.respond(getChat, {
      '@type': 'chat',
      'id': 55,
      'draft_message': {
        '@type': 'draftMessage',
        'input_message_text': {
          '@type': 'inputMessageText',
          'text': {
            '@type': 'formattedText',
            'text': 'saved draft',
            'entities': [],
          },
        },
      },
    });
    expect((await loadFuture)?.text, 'saved draft');

    final saveFuture = harness.client.saveChatDraft(
      chatId: const ChatId(55),
      text: 'new draft',
      messageThreadId: 42,
    );
    final save = await harness.nextRequest('setChatDraftMessage');
    expect(save.body['topic_id'], {
      '@type': 'messageTopicForum',
      'forum_topic_id': 42,
    });
    final draft = save.body['draft_message'] as Map<String, dynamic>;
    final input = draft['input_message_text'] as Map<String, dynamic>;
    final formatted = input['text'] as Map<String, dynamic>;
    expect(formatted['text'], 'new draft');
    harness.respond(save, {'@type': 'ok'});
    await saveFuture;
    final updates = <TelegramChatDraftUpdate>[];
    final subscription = harness.client.updates
        .where((update) => update is TelegramChatDraftUpdate)
        .cast<TelegramChatDraftUpdate>()
        .listen(updates.add);
    harness.update({
      '@type': 'updateChatDraftMessage',
      'chat_id': 55,
      'draft_message': null,
      'positions': <Object?>[],
    });
    await _waitUntil(() => updates.length == 1);
    expect(updates.single.text, isEmpty);
    await subscription.cancel();
    await harness.close();
  });

  test('loads and terminates active Telegram sessions', () async {
    final harness = _Harness();
    await harness.start();
    final sessionsFuture = harness.client.loadActiveSessions();
    final request = await harness.requestAt(0, 'getActiveSessions');
    harness.respond(request, {
      '@type': 'sessions',
      'sessions': [
        {
          '@type': 'session',
          'id': 22,
          'application_name': 'Crossgram',
          'application_version': '1.0.0',
          'device_model': 'Desktop',
          'platform': 'Windows',
          'system_version': '11',
          'last_active_date': 1700000000,
          'is_current': false,
          'ip': '192.0.2.4',
          'country': 'ID',
        },
        {
          '@type': 'session',
          'id': 11,
          'application_name': 'Telegram',
          'application_version': '11.0',
          'device_model': 'Phone',
          'platform': 'Android',
          'system_version': '15',
          'last_active_date': 1690000000,
          'is_current': true,
        },
      ],
    });
    final sessions = await sessionsFuture;
    expect(sessions.map((session) => session.id), [11, 22]);
    expect(sessions.first.isCurrent, isTrue);
    expect(sessions.last.ipAddress, '192.0.2.4');

    final terminateFuture = harness.client.terminateSession(sessionId: 22);
    final terminate = await harness.nextRequest('terminateSession');
    expect(terminate.body['session_id'], 22);
    harness.respond(terminate, {'@type': 'ok'});
    await terminateFuture;
    await harness.close();
  });

  test('bulk delete sends unique valid message ids to TDLib', () async {
    final harness = _Harness();
    await harness.start();
    final deleteFuture = harness.client.deleteMessages(
      chatId: ChatId(55),
      messageIds: [8, 8, 0, 9],
      revoke: true,
    );
    final delete = await harness.requestAt(0, 'deleteMessages');
    expect(delete.body['chat_id'], 55);
    expect(delete.body['message_ids'], [8, 9]);
    expect(delete.body['revoke'], isTrue);
    harness.respond(delete, {'@type': 'ok'});
    await deleteFuture;
    await harness.close();
  });

  test('bulk forward sends the complete message id list to TDLib', () async {
    final harness = _Harness();
    await harness.start();
    final forwardFuture = harness.client.forwardMessages(
      fromChatId: ChatId(55),
      messageIds: [8, 8, 9],
      toChatId: ChatId(77),
    );
    final forward = await harness.requestAt(0, 'forwardMessages');
    expect(forward.body['chat_id'], 77);
    expect(forward.body['from_chat_id'], 55);
    expect(forward.body['message_ids'], [8, 9]);
    harness.respond(forward, {
      '@type': 'messages',
      'messages': [
        {'@type': 'message', 'id': 108},
        {'@type': 'message', 'id': 109},
      ],
    });
    await forwardFuture;
    await harness.close();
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

  test('updates the authenticated Telegram profile through TDLib', () async {
    final harness = _Harness();
    await harness.start();
    final updateFuture = harness.client.updateMyProfile(
      firstName: ' Sanova ',
      lastName: ' User ',
      bio: ' Cross-platform Telegram client ',
    );
    final setName = await harness.requestAt(0, 'setName');
    expect(setName.body['first_name'], 'Sanova');
    expect(setName.body['last_name'], 'User');
    harness.respond(setName, {'@type': 'ok'});
    final setBio = await harness.requestAt(1, 'setBio');
    expect(setBio.body['bio'], 'Cross-platform Telegram client');
    harness.respond(setBio, {'@type': 'ok'});
    await updateFuture;
    await harness.close();
  });

  test(
    'leaves a Telegram chat through the explicit membership action',
    () async {
      final harness = _Harness();
      await harness.start();
      final leaveFuture = harness.client.leaveChat(chatId: ChatId(777));
      final leave = await harness.requestAt(0, 'leaveChat');
      expect(leave.body['chat_id'], 777);
      harness.respond(leave, {'@type': 'ok'});
      await leaveFuture;
      await harness.close();
    },
  );

  test(
    'joins a Telegram chat through the explicit membership action',
    () async {
      final harness = _Harness();
      await harness.start();
      final joinFuture = harness.client.joinChat(chatId: ChatId(778));
      final join = await harness.requestAt(0, 'joinChat');
      expect(join.body['chat_id'], 778);
      harness.respond(join, {'@type': 'ok'});
      final refresh = await harness.requestAt(1, 'getChat');
      expect(refresh.body['chat_id'], 778);
      harness.respond(refresh, {
        '@type': 'chat',
        'id': 778,
        'title': 'Joined chat',
        'type': {
          '@type': 'chatTypeSupergroup',
          'supergroup_id': 99,
          'is_channel': false,
        },
        'positions': <Object?>[],
      });
      await joinFuture;
      await harness.close();
    },
  );

  test('joins a Telegram chat through an invite link', () async {
    final harness = _Harness();
    await harness.start();
    final joinFuture = harness.client.joinChatByInviteLink(
      inviteLink: '  https://t.me/+example  ',
    );
    final join = await harness.requestAt(0, 'joinChatByInviteLink');
    expect(join.body['invite_link'], 'https://t.me/+example');
    harness.respond(join, {'@type': 'chat', 'id': 779});
    final refresh = await harness.requestAt(1, 'getChat');
    expect(refresh.body['chat_id'], 779);
    harness.respond(refresh, {
      '@type': 'chat',
      'id': 779,
      'title': 'Invite chat',
      'type': {
        '@type': 'chatTypeSupergroup',
        'supergroup_id': 100,
        'is_channel': false,
      },
      'positions': <Object?>[],
    });
    await joinFuture;
    await harness.close();
  });

  test('loads Telegram group members with authoritative roles', () async {
    final harness = _Harness();
    await harness.start();
    final membersFuture = harness.client.loadChatMembers(
      chatId: ChatId(780),
      limit: 10,
    );
    final getChat = await harness.requestAt(0, 'getChat');
    harness.respond(getChat, {
      '@type': 'chat',
      'id': 780,
      'title': 'Members',
      'type': {
        '@type': 'chatTypeSupergroup',
        'supergroup_id': 101,
        'is_channel': false,
      },
      'positions': <Object?>[],
    });
    final list = await harness.nextRequest('getSupergroupMembers');
    expect(list.body['supergroup_id'], 101);
    expect(list.body['limit'], 10);
    harness.respond(list, {
      '@type': 'chatMembers',
      'total_count': 1,
      'members': [
        {
          '@type': 'chatMember',
          'member_id': {'@type': 'messageSenderUser', 'user_id': 55},
          'status': {'@type': 'chatMemberStatusMember'},
        },
      ],
    });
    final getUser = await harness.nextRequest('getUser');
    harness.respond(getUser, {
      '@type': 'user',
      'id': 55,
      'first_name': 'Ada',
      'last_name': 'Lovelace',
      'username': 'ada',
    });
    final getMember = await harness.nextRequest('getChatMember');
    expect(getMember.body['chat_id'], 780);
    harness.respond(getMember, {
      '@type': 'chatMember',
      'status': {'@type': 'chatMemberStatusAdministrator'},
    });
    final members = await membersFuture;
    expect(members, hasLength(1));
    expect(members.single.displayName, 'Ada Lovelace');
    expect(members.single.username, 'ada');
    expect(members.single.role, TelegramChatMemberRole.administrator);
    await harness.close();
  });

  test(
    'guards member moderation by TDLib admin rights and maps ban status',
    () async {
      final harness = _Harness();
      await harness.start();
      final canManageFuture = harness.client.canManageChatMembers(
        chatId: ChatId(781),
      );
      final getMe = await harness.requestAt(0, 'getMe');
      harness.respond(getMe, {
        '@type': 'user',
        'id': 10,
        'first_name': 'Owner',
        'last_name': '',
      });
      final getMember = await harness.nextRequest('getChatMember');
      harness.respond(getMember, {
        '@type': 'chatMember',
        'status': {
          '@type': 'chatMemberStatusAdministrator',
          'rights': {'can_restrict_members': true},
        },
      });
      expect(await canManageFuture, isTrue);

      final requestCountBeforePromotionCheck = harness.native.sent.length;
      final canPromoteFuture = harness.client.canPromoteChatMembers(
        chatId: ChatId(781),
      );
      final promoteCheck = await harness.nextRequest(
        'getChatMember',
        afterIndex: requestCountBeforePromotionCheck,
      );
      harness.respond(promoteCheck, {
        '@type': 'chatMember',
        'status': {
          '@type': 'chatMemberStatusAdministrator',
          'rights': {'can_promote_members': true},
        },
      });
      expect(await canPromoteFuture, isTrue);

      final promoteFuture = harness.client.promoteChatMember(
        chatId: ChatId(781),
        userId: 55,
        rights: const TelegramChatMemberAdminRights(canInviteUsers: true),
      );
      final promote = await harness.nextRequest('setChatMemberStatus');
      expect(promote.body['status']['@type'], 'chatMemberStatusAdministrator');
      expect(promote.body['status']['rights']['can_invite_users'], isTrue);
      harness.respond(promote, {'@type': 'ok'});
      await promoteFuture;

      final requestCountBeforeBan = harness.native.sent.length;
      final banFuture = harness.client.banChatMember(
        chatId: ChatId(781),
        userId: 55,
      );
      final ban = await harness.nextRequest(
        'setChatMemberStatus',
        afterIndex: requestCountBeforeBan,
      );
      expect(ban.body['chat_id'], 781);
      expect(ban.body['member_id']['user_id'], 55);
      expect(ban.body['status']['@type'], 'chatMemberStatusBanned');
      harness.respond(ban, {'@type': 'ok'});
      await banFuture;
      final requestCountBeforeRestrict = harness.native.sent.length;
      final restrictFuture = harness.client.restrictChatMember(
        chatId: ChatId(781),
        userId: 55,
      );
      final restrict = await harness.nextRequest(
        'setChatMemberStatus',
        afterIndex: requestCountBeforeRestrict,
      );
      expect(restrict.body['status']['@type'], 'chatMemberStatusRestricted');
      expect(restrict.body['status']['is_member'], isTrue);
      expect(
        restrict.body['status']['permissions']['can_send_basic_messages'],
        isFalse,
      );
      harness.respond(restrict, {'@type': 'ok'});
      await restrictFuture;
      await harness.close();
    },
  );

  test('manages Telegram invite links with invite rights', () async {
    final harness = _Harness();
    await harness.start();
    final canManageFuture = harness.client.canManageInviteLinks(
      chatId: ChatId(782),
    );
    final getMe = await harness.requestAt(0, 'getMe');
    harness.respond(getMe, {
      '@type': 'user',
      'id': 10,
      'first_name': 'Owner',
      'last_name': '',
    });
    final member = await harness.nextRequest('getChatMember');
    harness.respond(member, {
      '@type': 'chatMember',
      'status': {
        '@type': 'chatMemberStatusAdministrator',
        'rights': {'can_invite_users': true},
      },
    });
    expect(await canManageFuture, isTrue);

    final linksFuture = harness.client.loadInviteLinks(chatId: ChatId(782));
    final linksRequest = await harness.nextRequest('getChatInviteLinks');
    expect(linksRequest.body['creator_user_id'], 10);
    harness.respond(linksRequest, {
      '@type': 'chatInviteLinks',
      'invite_links': [
        {
          '@type': 'chatInviteLink',
          'invite_link': 'https://t.me/+abc',
          'name': 'Public',
          'member_limit': 0,
          'creates_join_request': false,
          'is_revoked': false,
        },
      ],
    });
    expect((await linksFuture).single.link, 'https://t.me/+abc');

    final createFuture = harness.client.createInviteLink(
      chatId: ChatId(782),
      name: 'Review first',
      createsJoinRequest: true,
    );
    final createRequest = await harness.nextRequest('createChatInviteLink');
    expect(createRequest.body['creates_join_request'], isTrue);
    harness.respond(createRequest, {
      '@type': 'chatInviteLink',
      'invite_link': 'https://t.me/+review',
      'name': 'Review first',
      'member_limit': 0,
      'creates_join_request': true,
      'is_revoked': false,
    });
    expect((await createFuture).link, 'https://t.me/+review');

    final revokeFuture = harness.client.revokeInviteLink(
      chatId: ChatId(782),
      inviteLink: 'https://t.me/+abc',
    );
    final revokeRequest = await harness.nextRequest('revokeChatInviteLink');
    expect(revokeRequest.body['invite_link'], 'https://t.me/+abc');
    harness.respond(revokeRequest, {'@type': 'ok'});
    await revokeFuture;
    await harness.close();
  });

  test('loads and processes Telegram chat join requests', () async {
    final harness = _Harness();
    await harness.start();
    final requestsFuture = harness.client.loadJoinRequests(
      chatId: ChatId(783),
      limit: 10,
    );
    final list = await harness.nextRequest('getChatJoinRequests');
    expect(list.body['chat_id'], 783);
    expect(list.body['limit'], 10);
    harness.respond(list, {
      '@type': 'chatJoinRequests',
      'requests': [
        {
          '@type': 'chatJoinRequest',
          'user_id': 66,
          'date': 1700000000,
          'bio': 'Please let me in',
          'invite_link': 'https://t.me/+abc',
        },
      ],
    });
    final user = await harness.nextRequest('getUser');
    harness.respond(user, {
      '@type': 'user',
      'id': 66,
      'first_name': 'Grace',
      'last_name': 'Hopper',
    });
    final request = (await requestsFuture).single;
    expect(request.displayName, 'Grace Hopper');
    expect(request.bio, 'Please let me in');

    final processFuture = harness.client.processJoinRequest(
      chatId: ChatId(783),
      userId: 66,
      approve: true,
    );
    final process = await harness.nextRequest('processChatJoinRequest');
    expect(process.body['user_id'], 66);
    expect(process.body['approve'], isTrue);
    harness.respond(process, {'@type': 'ok'});
    await processFuture;
    await harness.close();
  });
}

Map<String, dynamic> _story({required int id}) => {
  '@type': 'story',
  'id': id,
  'poster_chat_id': 55,
  'date': 1700000000,
  'is_being_posted': false,
  'is_being_edited': false,
  'is_edited': false,
  'is_posted_to_chat_page': false,
  'is_visible_only_for_self': false,
  'can_be_added_to_album': true,
  'can_be_deleted': true,
  'can_be_edited': true,
  'can_be_forwarded': true,
  'can_be_replied': true,
  'can_set_privacy_settings': true,
  'can_toggle_is_posted_to_chat_page': true,
  'can_get_statistics': false,
  'can_get_interactions': false,
  'has_expired_viewers': false,
  'repost_info': null,
  'interaction_info': {
    '@type': 'storyInteractionInfo',
    'view_count': 0,
    'forward_count': 0,
    'reaction_count': 0,
    'recent_viewer_user_ids': <int>[],
  },
  'chosen_reaction_type': null,
  'privacy_settings': {
    '@type': 'storyPrivacySettingsEveryone',
    'except_user_ids': <int>[],
  },
  'content': {
    '@type': 'storyContentPhoto',
    'photo': {
      '@type': 'photo',
      'has_stickers': false,
      'minithumbnail': null,
      'sizes': <Object?>[],
    },
  },
  'areas': <Object?>[],
  'caption': {'@type': 'formattedText', 'text': '', 'entities': <Object?>[]},
  'music': null,
  'album_ids': <int>[],
};

Map<String, dynamic> _secretChat({required int id}) => {
  '@type': 'secretChat',
  'id': id,
  'user_id': 901,
  'state': {'@type': 'secretChatStatePending'},
  'is_outbound': true,
  'key_hash': <int>[],
  'layer': 144,
};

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

Map<String, dynamic> _photoMessage({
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
    '@type': 'messagePhoto',
    'photo': {
      '@type': 'photo',
      'sizes': [
        {
          '@type': 'photoSize',
          'type': 'x',
          'photo': {
            '@type': 'file',
            'id': 700 + id,
            'size': 4096,
            'local': {
              'path': '',
              'can_be_downloaded': true,
              'is_downloading_completed': false,
            },
          },
        },
      ],
    },
    'caption': {
      '@type': 'formattedText',
      'text': 'photo caption',
      'entities': <Object?>[],
    },
  },
};

Map<String, dynamic> _pollMessage({required int id}) => {
  'id': id,
  'chat_id': 55,
  'date': 1700000000,
  'is_outgoing': false,
  'is_from_offline': false,
  'sending_state': null,
  'content': {
    '@type': 'messagePoll',
    'poll': {
      '@type': 'poll',
      'id': 42,
      'question': {
        '@type': 'formattedText',
        'text': 'Which platform?',
        'entities': [],
      },
      'options': [
        {
          '@type': 'pollOption',
          'id': '0',
          'text': {'@type': 'formattedText', 'text': 'Windows', 'entities': []},
          'voter_count': 1,
          'vote_percentage': 50,
          'is_chosen': false,
          'is_being_chosen': false,
        },
        {
          '@type': 'pollOption',
          'id': '1',
          'text': {'@type': 'formattedText', 'text': 'Android', 'entities': []},
          'voter_count': 1,
          'vote_percentage': 50,
          'is_chosen': false,
          'is_being_chosen': false,
        },
      ],
      'total_voter_count': 2,
      'is_anonymous': true,
      'type': {
        '@type': 'pollTypeQuiz',
        'correct_option_ids': [0],
        'explanation': {
          '@type': 'formattedText',
          'text': 'TDLib says Windows.',
          'entities': [],
        },
      },
      'allows_multiple_answers': false,
      'allows_revoting': true,
      'can_be_closed': false,
      'is_closed': false,
    },
    'is_anonymous': true,
    'allow_multiple_answers': false,
    'is_closed': false,
  },
};

Map<String, dynamic> _mediaMessage({
  required int id,
  required Map<String, dynamic> content,
}) => {
  'id': id,
  'chat_id': 55,
  'date': 1700000000,
  'is_outgoing': false,
  'is_from_offline': false,
  'sending_state': null,
  'content': content,
};

Map<String, dynamic> _file({required int id, required int size}) => {
  '@type': 'file',
  'id': id,
  'size': size,
  'local': {
    'path': '',
    'can_be_downloaded': true,
    'is_downloading_completed': false,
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
