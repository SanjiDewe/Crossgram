import 'dart:async';
import 'dart:convert';

import '../../core/security/secure_secret_store.dart';
import '../../features/chat/domain/chat_id.dart';
import '../application/telegram_authorization_port.dart';
import '../application/telegram_chat_history_port.dart';
import '../application/telegram_client_port.dart';
import '../application/telegram_message_actions_port.dart';
import '../domain/telegram_models.dart';
import 'local_telegram_session_destroyer.dart';
import 'td_json_event_receiver.dart';
import 'td_json_ffi.dart';
import 'td_json_request_router.dart';

final class TdLibRequestException implements Exception {
  const TdLibRequestException({required this.code});

  final int code;
}

final class TdJsonTelegramClient
    implements
        TelegramClientPort,
        TelegramChatHistoryPort,
        TelegramAuthorizationPort,
        TelegramMessageActionsPort {
  TdJsonTelegramClient({
    required TdJsonRequestRouter router,
    required LocalTelegramSessionDestroyer sessionDestroyer,
    TdJsonEventReceiver? receiver,
    this.sendConfirmationTimeout = const Duration(seconds: 20),
  }) : _router = router,
       _receiver = receiver ?? TdJsonEventReceiver(router),
       // A public named parameter cannot initialize this private field directly.
       // ignore: prefer_initializing_formals
       _sessionDestroyer = sessionDestroyer;

  factory TdJsonTelegramClient.native({
    LocalTelegramSessionDestroyer? sessionDestroyer,
    Duration sendConfirmationTimeout = const Duration(seconds: 20),
  }) {
    final router = TdJsonRequestRouter(FfiTdJsonNativePort());
    return TdJsonTelegramClient(
      router: router,
      sessionDestroyer:
          sessionDestroyer ??
          FilesystemLocalTelegramSessionDestroyer(
            SecureSecretStore(FlutterSecureStoragePort()),
          ),
      sendConfirmationTimeout: sendConfirmationTimeout,
    );
  }

  final TdJsonRequestRouter _router;
  final TdJsonEventReceiver _receiver;
  final LocalTelegramSessionDestroyer _sessionDestroyer;
  final Duration sendConfirmationTimeout;
  final _updates = StreamController<TelegramUpdate>.broadcast();
  final _authorizationStates =
      StreamController<TelegramAuthorizationState>.broadcast();
  final _sendAttempts = <String, _SendAttempt>{};
  final _sendAttemptsByTemporaryMessageId = <int, _SendAttempt>{};
  final _sendAttemptsBySendingId = <int, _SendAttempt>{};
  final _messageDirections = <(int, int), bool>{};

  TelegramAuthorizationState _authorizationState =
      const TelegramAuthorizationInitializing();
  TelegramClientConfiguration? _configuration;
  StreamSubscription<Map<String, dynamic>>? _updateSubscription;
  int _nextSendingId = 0;
  bool _started = false;
  bool _closed = false;
  bool _liveUpdates = false;
  bool _tdlibParametersRequested = false;

  @override
  Stream<TelegramUpdate> get updates => _updates.stream;

  @override
  Stream<TelegramAuthorizationState> get authorizationStates =>
      _authorizationStates.stream;

  @override
  TelegramAuthorizationState get authorizationState => _authorizationState;

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {
    if (_closed) {
      throw StateError('TDLib client is closed');
    }
    if (_started) {
      throw StateError('TDLib client is already started');
    }
    _validateConfiguration(configuration);
    _configuration = configuration;
    _updateSubscription = _router.updates.listen(_handleUpdate);
    _router.execute({
      '@type': 'setLogVerbosityLevel',
      'new_verbosity_level': 1,
    });
    _receiver.start();
    _started = true;
    unawaited(_requestInitialAuthorizationState());
  }

  Future<void> _requestInitialAuthorizationState() async {
    try {
      final state = await _request({'@type': 'getAuthorizationState'});
      _handleAuthorizationState(state);
    } on TdLibRequestException catch (error) {
      _setAuthorizationState(TelegramAuthorizationFailure(code: error.code));
    } on Object {
      _setAuthorizationState(
        const TelegramAuthorizationUnsupported('initialization_failed'),
      );
    }
  }

  @override
  Future<TelegramAccount> getMe() async {
    final response = await _request({'@type': 'getMe'});
    final firstName = _asString(response['first_name']);
    final lastName = _asString(response['last_name']);
    return TelegramAccount(
      userId: _requiredInt(response, 'id'),
      displayName: '$firstName $lastName'.trim(),
    );
  }

  @override
  Future<List<TelegramChatSummary>> loadPrivateChats({
    required int limit,
  }) async {
    if (limit <= 0 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 100');
    }
    try {
      await _request({
        '@type': 'loadChats',
        'chat_list': {'@type': 'chatListMain'},
        'limit': limit,
      });
    } on TdLibRequestException catch (error) {
      if (error.code != 404) {
        rethrow;
      }
    }
    final chats = await _request({
      '@type': 'getChats',
      'chat_list': {'@type': 'chatListMain'},
      'limit': limit,
    });
    final chatIds = chats['chat_ids'];
    if (chatIds is! List<Object?>) {
      throw const TdJsonProtocolException('chat_ids_not_list');
    }

    final result = <TelegramChatSummary>[];
    for (final rawChatId in chatIds) {
      final chatId = _asInt(rawChatId);
      if (chatId == null) {
        throw const TdJsonProtocolException('chat_id_not_integer');
      }
      final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
      final type = chat['type'];
      if (type is! Map<String, dynamic> || type['@type'] != 'chatTypePrivate') {
        continue;
      }
      final lastMessage = chat['last_message'];
      final lastActivitySeconds = lastMessage is Map<String, dynamic>
          ? _asInt(lastMessage['date']) ?? 0
          : 0;
      result.add(
        TelegramChatSummary(
          chatId: ChatId(chatId),
          title: _asString(chat['title']),
          lastActivityUnixMilliseconds: lastActivitySeconds * 1000,
        ),
      );
    }
    return result;
  }

  @override
  Future<List<TelegramMessageUpdate>> loadTextHistory({
    required ChatId chatId,
    required int limit,
  }) async {
    if (limit <= 0 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 100');
    }
    final response = await _request({
      '@type': 'getChatHistory',
      'chat_id': chatId.value,
      'from_message_id': 0,
      'offset': 0,
      'limit': limit,
      'only_local': false,
    });
    final values = response['messages'];
    if (values is! List<Object?>) {
      throw const TdJsonProtocolException('history_messages_not_list');
    }
    final result = <TelegramMessageUpdate>[];
    for (final value in values.reversed) {
      if (value == null) continue;
      if (value is! Map<String, dynamic>) {
        throw const TdJsonProtocolException('history_message_invalid');
      }
      final mapped = _mapTextMessage(
        value,
        delivery: TelegramUpdateDelivery.synchronized,
      );
      if (mapped != null && mapped.chatId == chatId) {
        result.add(mapped);
      }
    }
    return List<TelegramMessageUpdate>.unmodifiable(result);
  }

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
  }) => _sendText(
    chatId: chatId,
    text: text,
    idempotencyKey: idempotencyKey,
    replyToMessageId: null,
  );

  Future<TelegramSendReceipt> _sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    required int? replyToMessageId,
  }) async {
    if (text.isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }
    if (idempotencyKey.isEmpty) {
      throw ArgumentError.value(
        idempotencyKey,
        'idempotencyKey',
        'must not be empty',
      );
    }
    final existing = _sendAttempts[idempotencyKey];
    if (existing != null) {
      if (existing.chatId != chatId) {
        throw ArgumentError(
          'An idempotency key cannot be reused for another chat',
        );
      }
      final receipt = existing.receipt;
      if (receipt != null) {
        return receipt;
      }
      if (existing.confirmedNotSent) {
        throw const TelegramSendRejected(0);
      }
      throw const TelegramSendOutcomeUnknown();
    }

    final sendingId = _allocateSendingId();
    final attempt = _SendAttempt(
      chatId: chatId,
      idempotencyKey: idempotencyKey,
      sendingId: sendingId,
    );
    _sendAttempts[idempotencyKey] = attempt;
    _sendAttemptsBySendingId[sendingId] = attempt;

    Map<String, dynamic> message;
    try {
      message = await _request({
        '@type': 'sendMessage',
        'chat_id': chatId.value,
        'topic_id': null,
        'reply_to': replyToMessageId == null
            ? null
            : {
                '@type': 'inputMessageReplyToMessage',
                'message_id': replyToMessageId,
                'quote': null,
                'checklist_task_id': 0,
                'poll_option_id': '',
              },
        'options': {
          '@type': 'messageSendOptions',
          'disable_notification': false,
          'from_background': false,
          'protect_content': false,
          'allow_paid_broadcast': false,
          'paid_message_star_count': 0,
          'update_order_of_installed_sticker_sets': false,
          'scheduling_state': null,
          'effect_id': 0,
          'sending_id': sendingId,
          'only_preview': false,
        },
        'reply_markup': null,
        'input_message_content': {
          '@type': 'inputMessageText',
          'text': {
            '@type': 'formattedText',
            'text': text,
            'entities': <Object?>[],
          },
          'link_preview_options': null,
          'clear_draft': false,
        },
      }).timeout(sendConfirmationTimeout);
    } on TdLibRequestException catch (error) {
      _completeSendFailed(attempt);
      throw TelegramSendRejected(error.code);
    } on Object {
      throw const TelegramSendOutcomeUnknown();
    }

    _bindPendingMessage(attempt, message);
    if (message['sending_state'] == null) {
      final messageId = _asInt(message['id']);
      if (messageId != null && messageId > 0) {
        _completeSendSucceeded(attempt, messageId);
      }
    }

    try {
      return await attempt.completion.future.timeout(sendConfirmationTimeout);
    } on TimeoutException {
      throw const TelegramSendOutcomeUnknown();
    }
  }

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) async {
    final attempt = _sendAttempts[idempotencyKey];
    if (attempt == null || attempt.chatId != chatId) {
      return const TelegramSendReconciliation.unknown();
    }
    final receipt = attempt.receipt;
    if (receipt != null) {
      return TelegramSendReconciliation.sent(receipt);
    }
    if (attempt.confirmedNotSent) {
      return const TelegramSendReconciliation.confirmedNotSent();
    }
    return const TelegramSendReconciliation.unknown();
  }

  @override
  Future<TelegramSendReceipt> replyText({
    required ChatId chatId,
    required int replyToMessageId,
    required String text,
    required String idempotencyKey,
  }) {
    _requireMessageId(replyToMessageId);
    return _sendText(
      chatId: chatId,
      text: text,
      idempotencyKey: idempotencyKey,
      replyToMessageId: replyToMessageId,
    );
  }

  @override
  Future<void> editText({
    required ChatId chatId,
    required int messageId,
    required String text,
  }) async {
    _requireMessageId(messageId);
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be blank');
    }
    await _request({
      '@type': 'editMessageText',
      'chat_id': chatId.value,
      'message_id': messageId,
      'reply_markup': null,
      'input_message_content': _inputMessageText(text),
    });
  }

  @override
  Future<void> deleteMessage({
    required ChatId chatId,
    required int messageId,
    required bool revoke,
  }) async {
    _requireMessageId(messageId);
    await _request({
      '@type': 'deleteMessages',
      'chat_id': chatId.value,
      'message_ids': [messageId],
      'revoke': revoke,
    });
  }

  @override
  Future<TelegramForwardReceipt> forwardMessage({
    required ChatId fromChatId,
    required int messageId,
    required ChatId toChatId,
  }) async {
    _requireMessageId(messageId);
    final response = await _request({
      '@type': 'forwardMessages',
      'chat_id': toChatId.value,
      'topic_id': null,
      'from_chat_id': fromChatId.value,
      'message_ids': [messageId],
      'options': null,
      'send_copy': false,
      'remove_caption': false,
    });
    final messages = response['messages'];
    if (messages is! List<Object?> || messages.length != 1) {
      throw const TdJsonProtocolException('forwarded_messages_invalid');
    }
    final forwarded = messages.single;
    if (forwarded is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('forwarded_message_missing');
    }
    return TelegramForwardReceipt(
      fromChatId: fromChatId,
      sourceMessageId: messageId,
      toChatId: toChatId,
      forwardedMessageId: _requiredInt(forwarded, 'id'),
    );
  }

  @override
  Future<void> submitPhoneNumber(String phoneNumber) => _submitForState(
    expected: TelegramAuthorizationWaitPhoneNumber,
    request: {
      '@type': 'setAuthenticationPhoneNumber',
      'phone_number': phoneNumber,
      'settings': null,
    },
    value: phoneNumber,
  );

  @override
  Future<void> submitEmailAddress(String emailAddress) => _submitForState(
    expected: TelegramAuthorizationWaitEmailAddress,
    request: {
      '@type': 'setAuthenticationEmailAddress',
      'email_address': emailAddress,
    },
    value: emailAddress,
  );

  @override
  Future<void> submitEmailCode(String code) => _submitForState(
    expected: TelegramAuthorizationWaitEmailCode,
    request: {
      '@type': 'checkAuthenticationEmailCode',
      'code': {'@type': 'emailAddressAuthenticationCode', 'code': code},
    },
    value: code,
  );

  @override
  Future<void> submitAuthenticationCode(String code) => _submitForState(
    expected: TelegramAuthorizationWaitCode,
    request: {'@type': 'checkAuthenticationCode', 'code': code},
    value: code,
  );

  @override
  Future<void> submitPassword(String password) => _submitForState(
    expected: TelegramAuthorizationWaitPassword,
    request: {'@type': 'checkAuthenticationPassword', 'password': password},
    value: password,
  );

  @override
  Future<void> registerUser({
    required String firstName,
    required String lastName,
  }) async {
    _requireAuthorizationState(TelegramAuthorizationWaitRegistration);
    if (firstName.trim().isEmpty) {
      throw ArgumentError.value(firstName, 'firstName', 'must not be empty');
    }
    await _request({
      '@type': 'registerUser',
      'first_name': firstName,
      'last_name': lastName,
      'disable_notification': false,
    });
  }

  @override
  Future<void> requestQrCodeAuthentication() async {
    _requireAuthorizationState(TelegramAuthorizationWaitPhoneNumber);
    await _request({
      '@type': 'requestQrCodeAuthentication',
      'other_user_ids': <Object?>[],
    });
  }

  @override
  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    if (_started) {
      try {
        await _request({'@type': 'close'}).timeout(const Duration(seconds: 5));
      } on Object {
        // Local shutdown must continue even if TDLib is already unavailable.
      }
    }
    _receiver.stop();
    await _updateSubscription?.cancel();
    for (final attempt in _sendAttempts.values) {
      if (!attempt.completion.isCompleted) {
        attempt.completion.completeError(const TelegramSendOutcomeUnknown());
      }
    }
    await _router.close();
    await _updates.close();
    await _authorizationStates.close();
  }

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async {
    final configuration = _configuration;
    if (configuration == null) {
      throw StateError('TDLib client was not configured');
    }
    await close();
    return _sessionDestroyer.destroy(configuration);
  }

  Future<void> _submitForState({
    required Type expected,
    required Map<String, dynamic> request,
    required String value,
  }) async {
    _requireAuthorizationState(expected);
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'must not be empty');
    }
    await _request(request);
  }

  void _requireAuthorizationState(Type expected) {
    if (_authorizationState.runtimeType != expected) {
      throw StateError('TDLib authorization state does not accept this input');
    }
  }

  Future<Map<String, dynamic>> _request(Map<String, dynamic> request) async {
    if (!_started && request['@type'] != 'close') {
      throw StateError('TDLib client is not started');
    }
    final response = await _router.send(request);
    if (response['@type'] == 'error') {
      throw TdLibRequestException(code: _asInt(response['code']) ?? 0);
    }
    return response;
  }

  void _handleUpdate(Map<String, dynamic> update) {
    switch (update['@type']) {
      case 'updateAuthorizationState':
        final state = update['authorization_state'];
        if (state is Map<String, dynamic>) {
          _handleAuthorizationState(state);
        }
      case 'updateConnectionState':
        final state = update['state'];
        if (state is Map<String, dynamic>) {
          _handleConnectionState(state['@type']);
        }
      case 'updateNewMessage':
        final message = update['message'];
        if (message is Map<String, dynamic>) {
          _handleNewMessage(message);
        }
      case 'updateMessageContent':
        final chatId = _asInt(update['chat_id']);
        final messageId = _asInt(update['message_id']);
        final content = update['new_content'];
        if (chatId != null &&
            messageId != null &&
            content is Map<String, dynamic>) {
          unawaited(_handleMessageContentUpdate(chatId, messageId, content));
        }
      case 'updateDeleteMessages':
        _handleDeletedMessages(update);
      case 'updateMessageSendSucceeded':
        final message = update['message'];
        final oldMessageId = _asInt(update['old_message_id']);
        if (message is Map<String, dynamic> && oldMessageId != null) {
          final attempt = _sendAttemptsByTemporaryMessageId[oldMessageId];
          final messageId = _asInt(message['id']);
          if (attempt != null && messageId != null && messageId > 0) {
            _completeSendSucceeded(attempt, messageId);
          }
          _handleSendSucceeded(oldMessageId, message);
        }
      case 'updateMessageSendFailed':
        final oldMessageId = _asInt(update['old_message_id']);
        if (oldMessageId != null) {
          final attempt = _sendAttemptsByTemporaryMessageId[oldMessageId];
          if (attempt != null) {
            _completeSendFailed(attempt);
          }
          final message = update['message'];
          final chatId = message is Map<String, dynamic>
              ? _asInt(message['chat_id'])
              : null;
          if (chatId != null) {
            _updates.add(
              TelegramMessageStatusUpdate(
                chatId: ChatId(chatId),
                messageId: oldMessageId,
                status: TelegramMessageStatus.failed,
              ),
            );
          }
        }
      case 'updateMessageSendAcknowledged':
        final chatId = _asInt(update['chat_id']);
        final messageId = _asInt(update['message_id']);
        if (chatId != null && messageId != null) {
          _updates.add(
            TelegramMessageStatusUpdate(
              chatId: ChatId(chatId),
              messageId: messageId,
              status: TelegramMessageStatus.sent,
            ),
          );
        }
      case 'updateChatReadOutbox':
        final chatId = _asInt(update['chat_id']);
        final lastReadMessageId = _asInt(update['last_read_outbox_message_id']);
        if (chatId != null && lastReadMessageId != null) {
          _updates.add(
            TelegramOutgoingReadUpdate(
              chatId: ChatId(chatId),
              lastReadMessageId: lastReadMessageId,
            ),
          );
        }
    }
  }

  void _handleAuthorizationState(Map<String, dynamic> state) {
    final type = state['@type'];
    switch (type) {
      case 'authorizationStateWaitTdlibParameters':
        _setAuthorizationState(const TelegramAuthorizationInitializing());
        if (!_tdlibParametersRequested) {
          _tdlibParametersRequested = true;
          unawaited(_setTdlibParameters());
        }
      case 'authorizationStateWaitPhoneNumber':
        _setAuthorizationState(const TelegramAuthorizationWaitPhoneNumber());
      case 'authorizationStateWaitEmailAddress':
        _setAuthorizationState(const TelegramAuthorizationWaitEmailAddress());
      case 'authorizationStateWaitEmailCode':
        _setAuthorizationState(const TelegramAuthorizationWaitEmailCode());
      case 'authorizationStateWaitCode':
        _setAuthorizationState(const TelegramAuthorizationWaitCode());
      case 'authorizationStateWaitPassword':
        _setAuthorizationState(
          TelegramAuthorizationWaitPassword(
            hint: _asString(state['password_hint']),
          ),
        );
      case 'authorizationStateWaitOtherDeviceConfirmation':
        final link = Uri.tryParse(_asString(state['link']));
        if (link == null) {
          _setAuthorizationState(
            const TelegramAuthorizationUnsupported(
              'authorizationStateWaitOtherDeviceConfirmation',
            ),
          );
        } else {
          _setAuthorizationState(
            TelegramAuthorizationWaitOtherDevice(link: link),
          );
        }
      case 'authorizationStateWaitRegistration':
        final terms = state['terms_of_service'];
        final text = terms is Map<String, dynamic> ? terms['text'] : null;
        _setAuthorizationState(
          TelegramAuthorizationWaitRegistration(
            termsOfServiceText: text is Map<String, dynamic>
                ? _asString(text['text'])
                : '',
            minimumUserAge: terms is Map<String, dynamic>
                ? _asInt(terms['min_user_age']) ?? 0
                : 0,
          ),
        );
      case 'authorizationStateReady':
        _setAuthorizationState(const TelegramAuthorizationReady());
      case 'authorizationStateLoggingOut':
      case 'authorizationStateClosing':
        _setAuthorizationState(const TelegramAuthorizationClosing());
      case 'authorizationStateClosed':
        _liveUpdates = false;
        _updates.add(
          const TelegramConnectionUpdate(TelegramConnectionState.closed),
        );
        _setAuthorizationState(const TelegramAuthorizationClosed());
      default:
        _setAuthorizationState(
          TelegramAuthorizationUnsupported(_asString(type)),
        );
    }
  }

  Future<void> _setTdlibParameters() async {
    final configuration = _configuration;
    if (configuration == null) {
      return;
    }
    try {
      await _request({
        '@type': 'setTdlibParameters',
        'use_test_dc': configuration.useTestDc,
        'database_directory': configuration.databaseDirectory,
        'files_directory': configuration.filesDirectory,
        'database_encryption_key': base64Encode(
          configuration.databaseEncryptionKey,
        ),
        'use_file_database': true,
        'use_chat_info_database': true,
        'use_message_database': true,
        'use_secret_chats': false,
        'api_id': configuration.apiId,
        'api_hash': configuration.apiHash,
        'system_language_code': configuration.systemLanguageCode,
        'device_model': configuration.deviceModel,
        'system_version': configuration.systemVersion,
        'application_version': configuration.applicationVersion,
      });
    } on TdLibRequestException catch (error) {
      _setAuthorizationState(TelegramAuthorizationFailure(code: error.code));
    }
  }

  void _handleConnectionState(Object? type) {
    final state = switch (type) {
      'connectionStateReady' => TelegramConnectionState.ready,
      'connectionStateWaitingForNetwork' => TelegramConnectionState.offline,
      'connectionStateConnectingToProxy' ||
      'connectionStateConnecting' ||
      'connectionStateUpdating' => TelegramConnectionState.connecting,
      _ => null,
    };
    if (state == null) {
      return;
    }
    _liveUpdates = state == TelegramConnectionState.ready;
    _updates.add(TelegramConnectionUpdate(state));
  }

  void _handleNewMessage(Map<String, dynamic> message) {
    final sendingState = message['sending_state'];
    if (sendingState is Map<String, dynamic> &&
        sendingState['@type'] == 'messageSendingStatePending') {
      final sendingId = _asInt(sendingState['sending_id']);
      final attempt = sendingId == null
          ? null
          : _sendAttemptsBySendingId[sendingId];
      if (attempt != null) {
        _bindPendingMessage(attempt, message);
      }
    }

    final mapped = _mapTextMessage(
      message,
      delivery: message['is_from_offline'] == true || !_liveUpdates
          ? TelegramUpdateDelivery.synchronized
          : TelegramUpdateDelivery.live,
    );
    if (mapped != null) _updates.add(mapped);
  }

  TelegramMessageUpdate? _mapTextMessage(
    Map<String, dynamic> message, {
    required TelegramUpdateDelivery delivery,
  }) {
    final content = message['content'];
    if (content is! Map<String, dynamic>) return null;
    final text = _messageText(content);
    if (text == null) return null;
    final chatId = _asInt(message['chat_id']);
    final messageId = _asInt(message['id']);
    if (chatId == null || messageId == null) return null;
    final isOutgoing = message['is_outgoing'] == true;
    _messageDirections[(chatId, messageId)] = isOutgoing;
    return TelegramMessageUpdate(
      chatId: ChatId(chatId),
      messageId: messageId,
      text: text,
      isOutgoing: isOutgoing,
      delivery: delivery,
      status: _messageStatus(message),
    );
  }

  void _handleSendSucceeded(int oldMessageId, Map<String, dynamic> message) {
    final chatId = _asInt(message['chat_id']);
    final messageId = _asInt(message['id']);
    final content = message['content'];
    if (chatId == null ||
        messageId == null ||
        content is! Map<String, dynamic>) {
      return;
    }
    final text = _messageText(content);
    if (text == null) return;
    _messageDirections.remove((chatId, oldMessageId));
    _messageDirections[(chatId, messageId)] = true;
    _updates.add(
      TelegramMessageIdentityChangedUpdate(
        chatId: ChatId(chatId),
        oldMessageId: oldMessageId,
        message: TelegramMessageUpdate(
          chatId: ChatId(chatId),
          messageId: messageId,
          text: text,
          isOutgoing: true,
          delivery: _liveUpdates
              ? TelegramUpdateDelivery.live
              : TelegramUpdateDelivery.synchronized,
          status: TelegramMessageStatus.sent,
        ),
      ),
    );
  }

  Future<void> _handleMessageContentUpdate(
    int chatId,
    int messageId,
    Map<String, dynamic> content,
  ) async {
    final text = _messageText(content);
    if (text == null) return;
    var isOutgoing = _messageDirections[(chatId, messageId)];
    if (isOutgoing == null) {
      try {
        final message = await _request({
          '@type': 'getMessage',
          'chat_id': chatId,
          'message_id': messageId,
        });
        isOutgoing = message['is_outgoing'] == true;
      } on Object {
        return;
      }
      _messageDirections[(chatId, messageId)] = isOutgoing;
    }
    _updates.add(
      TelegramMessageUpdate(
        chatId: ChatId(chatId),
        messageId: messageId,
        text: text,
        isOutgoing: isOutgoing,
        delivery: _liveUpdates
            ? TelegramUpdateDelivery.live
            : TelegramUpdateDelivery.synchronized,
      ),
    );
  }

  void _handleDeletedMessages(Map<String, dynamic> update) {
    final chatId = _asInt(update['chat_id']);
    final values = update['message_ids'];
    if (chatId == null || values is! List<Object?>) return;
    final messageIds = <int>[];
    for (final value in values) {
      final messageId = _asInt(value);
      if (messageId == null) return;
      messageIds.add(messageId);
      _messageDirections.remove((chatId, messageId));
    }
    if (messageIds.isEmpty) return;
    _updates.add(
      TelegramMessagesDeletedUpdate(
        chatId: ChatId(chatId),
        messageIds: List<int>.unmodifiable(messageIds),
        isPermanent: update['is_permanent'] == true,
      ),
    );
  }

  void _bindPendingMessage(_SendAttempt attempt, Map<String, dynamic> message) {
    final temporaryMessageId = _asInt(message['id']);
    if (temporaryMessageId != null) {
      attempt.temporaryMessageId = temporaryMessageId;
      _sendAttemptsByTemporaryMessageId[temporaryMessageId] = attempt;
    }
  }

  void _completeSendSucceeded(_SendAttempt attempt, int messageId) {
    if (attempt.receipt != null || attempt.confirmedNotSent) {
      return;
    }
    final receipt = TelegramSendReceipt(
      chatId: attempt.chatId,
      messageId: messageId,
      idempotencyKey: attempt.idempotencyKey,
    );
    attempt.receipt = receipt;
    if (!attempt.completion.isCompleted) {
      attempt.completion.complete(receipt);
    }
  }

  void _completeSendFailed(_SendAttempt attempt) {
    if (attempt.receipt != null || attempt.confirmedNotSent) {
      return;
    }
    attempt.confirmedNotSent = true;
    if (!attempt.completion.isCompleted) {
      attempt.completion.completeError(const TelegramSendRejected(0));
    }
  }

  int _allocateSendingId() {
    do {
      _nextSendingId = (_nextSendingId % 0x7ffffffe) + 1;
    } while (_sendAttemptsBySendingId.containsKey(_nextSendingId));
    return _nextSendingId;
  }

  void _setAuthorizationState(TelegramAuthorizationState state) {
    _authorizationState = state;
    _authorizationStates.add(state);
  }

  static void _validateConfiguration(
    TelegramClientConfiguration configuration,
  ) {
    if (configuration.apiId <= 0 ||
        configuration.apiHash.isEmpty ||
        configuration.databaseDirectory.isEmpty ||
        configuration.filesDirectory.isEmpty ||
        configuration.databaseEncryptionKey.isEmpty ||
        configuration.systemLanguageCode.isEmpty ||
        configuration.deviceModel.isEmpty ||
        configuration.applicationVersion.isEmpty) {
      throw ArgumentError('TDLib configuration contains an empty value');
    }
  }

  static Map<String, dynamic> _inputMessageText(String text) => {
    '@type': 'inputMessageText',
    'text': {'@type': 'formattedText', 'text': text, 'entities': <Object?>[]},
    'link_preview_options': null,
    'clear_draft': false,
  };

  static String? _messageText(Map<String, dynamic> content) {
    if (content['@type'] != 'messageText') return null;
    final formatted = content['text'];
    return formatted is Map<String, dynamic>
        ? _asString(formatted['text'])
        : null;
  }

  static TelegramMessageStatus _messageStatus(Map<String, dynamic> message) {
    final sendingState = message['sending_state'];
    if (sendingState is Map<String, dynamic>) {
      return switch (sendingState['@type']) {
        'messageSendingStatePending' => TelegramMessageStatus.sending,
        'messageSendingStateFailed' => TelegramMessageStatus.failed,
        _ => TelegramMessageStatus.sending,
      };
    }
    return TelegramMessageStatus.sent;
  }

  static void _requireMessageId(int messageId) {
    if (messageId == 0) {
      throw ArgumentError.value(messageId, 'messageId', 'must not be zero');
    }
  }

  static int _requiredInt(Map<String, dynamic> object, String key) {
    final value = _asInt(object[key]);
    if (value == null) {
      throw TdJsonProtocolException('${key}_not_integer');
    }
    return value;
  }

  static int? _asInt(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text),
    _ => null,
  };

  static String _asString(Object? value) => value is String ? value : '';
}

final class _SendAttempt {
  _SendAttempt({
    required this.chatId,
    required this.idempotencyKey,
    required this.sendingId,
  });

  final ChatId chatId;
  final String idempotencyKey;
  final int sendingId;
  final completion = Completer<TelegramSendReceipt>();
  int? temporaryMessageId;
  TelegramSendReceipt? receipt;
  bool confirmedNotSent = false;
}
