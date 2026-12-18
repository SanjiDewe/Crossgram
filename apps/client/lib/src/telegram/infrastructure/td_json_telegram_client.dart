import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/security/secure_secret_store.dart';
import '../../features/chat/domain/chat_id.dart';
import '../application/telegram_call_port.dart';
import '../application/telegram_call_availability_port.dart';
import '../application/telegram_authorization_port.dart';
import '../application/telegram_bot_port.dart';
import '../application/telegram_bulk_message_actions_port.dart';
import '../application/telegram_chat_actions_port.dart';
import '../application/telegram_chat_content_port.dart';
import '../application/telegram_chat_draft_port.dart';
import '../application/telegram_chat_activity_port.dart';
import '../application/telegram_chat_history_port.dart';
import '../application/telegram_chat_pinned_message_port.dart';
import '../application/telegram_chat_list_pagination_port.dart';
import '../application/telegram_chat_folder_port.dart';
import '../application/telegram_chat_send_capabilities_port.dart';
import '../application/telegram_chat_member_port.dart';
import '../application/telegram_chat_invite_port.dart';
import '../application/telegram_account_profile_port.dart';
import '../application/telegram_service_message_text_port.dart';
import '../application/telegram_chat_search_port.dart';
import '../application/telegram_chat_media_search_port.dart';
import '../application/telegram_client_port.dart';
import '../application/telegram_message_actions_port.dart';
import '../application/telegram_forum_topic_port.dart';
import '../application/telegram_message_reactions_port.dart';
import '../application/telegram_poll_port.dart';
import '../application/telegram_story_port.dart';
import '../application/telegram_secret_chat_port.dart';
import '../application/telegram_payment_port.dart';
import '../application/telegram_message_retry_port.dart';
import '../application/telegram_message_capabilities_port.dart';
import '../application/telegram_message_view_port.dart';
import '../application/telegram_user_presence_port.dart';
import '../application/telegram_peer_profile_port.dart';
import '../application/telegram_public_chat_search_port.dart';
import '../application/telegram_media_port.dart';
import '../application/telegram_sticker_port.dart';
import '../application/telegram_scheduled_message_port.dart';
import '../application/telegram_session_port.dart';
import '../domain/telegram_models.dart';
import 'telegram_calls_signaling_policy.dart';
import '../domain/telegram_story_models.dart';
import '../domain/telegram_secret_chat_models.dart';
import '../domain/telegram_payment_models.dart';
import '../domain/telegram_sticker_models.dart';
import 'local_telegram_session_destroyer.dart';
import 'td_json_event_receiver.dart';
import 'td_json_ffi.dart';
import 'td_json_request_router.dart';

final class TdLibRequestException
    implements TelegramAuthorizationRequestFailure {
  const TdLibRequestException({
    required this.code,
    required this.requestType,
    required this.message,
  });

  @override
  final int code;

  @override
  final String requestType;
  final String message;
}

final class TdJsonTelegramClient
    implements
        TelegramClientPort,
        TelegramChatActionsPort,
        TelegramChatContentPort,
        TelegramChatDraftPort,
        TelegramChatActivityPort,
        TelegramChatHistoryPort,
        TelegramChatPinnedMessagePort,
        TelegramChatListPaginationPort,
        TelegramChatFolderPort,
        TelegramChatSearchPort,
        TelegramExpandedSearchPort,
        TelegramMessageSearchPaginationPort,
        TelegramChatSendCapabilitiesPort,
        TelegramChatMemberPort,
        TelegramServiceMessageTextPort,
        TelegramAuthorizationPort,
        TelegramBotPort,
        TelegramMessageActionsPort,
        TelegramForumTopicPort,
        TelegramMessageReactionsPort,
        TelegramPollPort,
        TelegramStoryPort,
        TelegramSecretChatPort,
        TelegramPaymentPort,
        TelegramCallPort,
        TelegramCallAvailabilityPort,
        TelegramMessageRetryPort,
        TelegramMessageCapabilitiesPort,
        TelegramMessageViewPort,
        TelegramMediaPort,
        TelegramScheduledMessagePort,
        TelegramUserPresencePort,
        TelegramPeerProfilePort,
        TelegramPublicChatSearchPort,
        TelegramChatMediaSearchPort,
        TelegramStickerPort,
        TelegramSessionPort,
        TelegramBulkMessageActionsPort,
        TelegramAccountProfilePort,
        TelegramChatInvitePort {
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
  final _senderNames = <(TelegramSenderKind, int), String>{};
  final _senderAvatarFileIds = <int, (TelegramSenderKind, int)>{};
  final _senderAvatarPaths = <(TelegramSenderKind, int), String>{};
  TelegramSticker? _greetingSticker;
  final _memberCountLookups = <int>{};
  final _senderLookups = <(TelegramSenderKind, int), Future<void>>{};
  final _chatListQueryLimits = <String, int>{};
  final _exhaustedChatLists = <String>{};
  final _chatSummaries = <int, TelegramChatSummary>{};
  final _chatFolders = <int, TelegramChatFolder>{};
  int? _ownUserId;

  TelegramAuthorizationState _authorizationState =
      const TelegramAuthorizationInitializing();
  TelegramClientConfiguration? _configuration;
  StreamSubscription<Map<String, dynamic>>? _updateSubscription;
  int _nextSendingId = 0;
  bool _started = false;
  bool _closed = false;
  bool _liveUpdates = false;
  bool _tdlibParametersRequested = false;
  bool _notificationApiRequested = false;

  @override
  Stream<TelegramUpdate> get updates => _updates.stream;

  @override
  bool get hasMoreChats => _exhaustedChatLists.length < 2;

  @override
  Future<TelegramMessageCapabilities> getMessageCapabilities({
    required ChatId chatId,
    required int messageId,
  }) async {
    if (messageId <= 0) {
      throw ArgumentError.value(messageId, 'messageId', 'must be positive');
    }
    final properties = await _request({
      '@type': 'getMessageProperties',
      'chat_id': chatId.value,
      'message_id': messageId,
    });
    return TelegramMessageCapabilities(
      canReply: properties['can_be_replied'] == true,
      canCopy: properties['can_be_copied'] == true,
      canEdit: properties['can_be_edited'] == true,
      canForward: properties['can_be_forwarded'] == true,
      canDeleteForSelf: properties['can_be_deleted_only_for_self'] == true,
      canDeleteForEveryone: properties['can_be_deleted_for_all_users'] == true,
      canPin: properties['can_be_pinned'] == true,
      canUnpin: properties['can_be_unpinned'] == true,
    );
  }

  @override
  Future<List<TelegramForumTopic>> loadForumTopics({
    required ChatId chatId,
    String query = '',
    int limit = 100,
  }) async {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 100');
    }
    final response = await _request({
      '@type': 'getForumTopics',
      'chat_id': chatId.value,
      'query': query,
      'offset_date': 0,
      'offset_message_id': 0,
      'offset_forum_topic_id': 0,
      'limit': limit,
    });
    final rawTopics = response['topics'];
    if (rawTopics is! List<Object?>) return const [];
    final topics = <TelegramForumTopic>[];
    for (final raw in rawTopics) {
      if (raw is! Map<String, dynamic>) continue;
      final info = raw['info'];
      if (info is! Map<String, dynamic>) continue;
      final threadId = _asInt(info['message_thread_id']);
      if (threadId == null || threadId <= 0) continue;
      final icon = info['icon'];
      final iconMap = icon is Map<String, dynamic> ? icon : null;
      topics.add(
        TelegramForumTopic(
          chatId: chatId,
          messageThreadId: threadId,
          name: _asString(info['name']).trim(),
          isGeneral: info['is_general'] == true,
          isClosed: info['is_closed'] == true,
          isHidden: info['is_hidden'] == true,
          isPinned: raw['is_pinned'] == true,
          unreadCount: _asInt(raw['unread_count']) ?? 0,
          iconColor: _asInt(iconMap?['color']),
          iconCustomEmojiId: _nonEmptyString(iconMap?['custom_emoji_id']),
        ),
      );
    }
    return List.unmodifiable(topics);
  }

  @override
  Future<List<TelegramMessageUpdate>> loadForumTopicHistory({
    required ChatId chatId,
    required int messageThreadId,
    int fromMessageId = 0,
    int limit = 100,
  }) async {
    if (messageThreadId <= 0) {
      throw ArgumentError.value(messageThreadId, 'messageThreadId');
    }
    if (fromMessageId < 0) {
      throw ArgumentError.value(fromMessageId, 'fromMessageId');
    }
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 100');
    }
    final response = await _request({
      '@type': 'getForumTopicHistory',
      'chat_id': chatId.value,
      'message_thread_id': messageThreadId,
      'from_message_id': fromMessageId,
      'offset': 0,
      'limit': limit,
    });
    final rawMessages = response['messages'];
    if (rawMessages is! List<Object?>) return const [];
    final mapped = <TelegramMessageUpdate>[];
    for (final raw in rawMessages) {
      if (raw is! Map<String, dynamic>) continue;
      final message = _mapMessage(
        raw,
        delivery: TelegramUpdateDelivery.synchronized,
      );
      if (message != null) mapped.add(message);
    }
    return List.unmodifiable(mapped);
  }

  @override
  Future<List<TelegramAvailableReaction>> loadAvailableReactions() async {
    final result = await _request({
      '@type': 'getAvailableReactions',
      'is_tags': false,
      'limit': 100,
      'offset': '',
    });
    final values = result['reactions'];
    if (values is! List<Object?>) return const [];
    final mapped = <TelegramAvailableReaction>[];
    for (final value in values) {
      if (value is! Map<String, dynamic>) continue;
      final type = value['type'];
      if (type is! Map<String, dynamic>) continue;
      final reaction = _mapReactionType(type);
      if (reaction != null && !mapped.contains(reaction)) mapped.add(reaction);
    }
    return List.unmodifiable(mapped);
  }

  @override
  Future<void> setMessageReaction({
    required ChatId chatId,
    required int messageId,
    required TelegramAvailableReaction reaction,
    required bool selected,
  }) async {
    await _request({
      '@type': selected ? 'addMessageReaction' : 'removeMessageReaction',
      'chat_id': chatId.value,
      'message_id': messageId,
      'reaction_type': _reactionTypeJson(reaction.kind, reaction.value),
      if (selected) 'is_big': false,
      if (selected) 'update_recent_reactions': true,
    });
  }

  @override
  Future<TelegramSticker?> loadGreetingSticker() async {
    final response = await _request({'@type': 'getGreetingStickers'});
    final values = response['stickers'];
    if (values is! List<Object?>) return null;
    final stickers = values
        .whereType<Map<String, dynamic>>()
        .map(_mapSticker)
        .where((sticker) => sticker.fileId > 0)
        .toList(growable: false);
    if (stickers.isEmpty) return null;
    final sticker =
        stickers[DateTime.now().microsecondsSinceEpoch % stickers.length];
    _greetingSticker = sticker;
    _downloadFileInBackground(sticker.fileId);
    return sticker;
  }

  @override
  Future<List<TelegramStickerSet>> loadInstalledStickerSets() async {
    final response = await _request({
      '@type': 'getInstalledStickerSets',
      'is_masks': false,
      'is_emoji': false,
    });
    final ids = response['sticker_set_ids'];
    if (ids is! List<Object?>) return const [];
    final sets = <TelegramStickerSet>[];
    for (final value in ids) {
      final id = _asInt(value);
      if (id == null || id <= 0) continue;
      try {
        sets.add(await getStickerSet(id));
      } on Object {
        // A deleted or inaccessible set must not hide the remaining sets.
      }
    }
    return List.unmodifiable(sets);
  }

  @override
  Future<List<TelegramStickerSet>> searchStickerSets(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final response = await _request({
      '@type': 'searchStickerSets',
      'emojis': false,
      'query': trimmed,
    });
    final values = response['sets'];
    if (values is! List<Object?>) return const [];
    return List.unmodifiable(
      values.whereType<Map<String, dynamic>>().map(_mapStickerSet),
    );
  }

  @override
  Future<TelegramStickerSet> getStickerSet(int setId) async {
    _requirePositiveId(setId, 'setId');
    final response = await _request({
      '@type': 'getStickerSet',
      'set_id': setId,
    });
    final mapped = _mapStickerSet(response);
    if (mapped.id <= 0) {
      throw const TdJsonProtocolException('sticker_set_invalid');
    }
    return mapped;
  }

  @override
  Future<TelegramStickerSendReceipt> sendSticker({
    required ChatId chatId,
    required TelegramSticker sticker,
    required String idempotencyKey,
  }) {
    if (sticker.fileId <= 0) {
      throw ArgumentError.value(sticker.fileId, 'fileId');
    }
    return _sendText(
      chatId: chatId,
      text: '',
      idempotencyKey: idempotencyKey,
      replyToMessageId: null,
      inputMessageContent: {
        '@type': 'inputMessageSticker',
        'sticker': {'@type': 'inputFileId', 'id': sticker.fileId},
        'thumbnail': null,
        'width': sticker.width,
        'height': sticker.height,
        'emoji': sticker.emoji,
      },
    );
  }

  @override
  Future<List<TelegramCustomEmoji>> loadCustomEmojiStickers(
    List<String> customEmojiIds,
  ) async {
    final ids = customEmojiIds
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    if (ids.isEmpty) return const [];
    final response = await _request({
      '@type': 'getCustomEmojiStickers',
      'custom_emoji_ids': ids,
    });
    final values = response['stickers'];
    if (values is! List<Object?>) return const [];
    return List.unmodifiable(
      values.whereType<Map<String, dynamic>>().map(
        (value) => TelegramCustomEmoji(
          customEmojiId: _asString(value['custom_emoji_id']),
          sticker: _mapSticker(value, isCustomEmoji: true),
        ),
      ),
    );
  }

  @override
  Future<TelegramSendReceipt> sendPoll({
    required ChatId chatId,
    required String question,
    required List<String> options,
    required String idempotencyKey,
    bool isAnonymous = true,
    bool allowsMultipleAnswers = false,
    bool allowsRevoting = false,
    bool isQuiz = false,
    int? correctOptionId,
    String explanation = '',
  }) {
    final trimmedQuestion = question.trim();
    final trimmedOptions = options.map((option) => option.trim()).toList();
    if (trimmedQuestion.isEmpty || trimmedQuestion.length > 255) {
      throw ArgumentError.value(
        question,
        'question',
        'must be 1-255 characters',
      );
    }
    if (trimmedOptions.length < 2 || trimmedOptions.length > 10) {
      throw ArgumentError.value(options, 'options', 'must contain 2-10 items');
    }
    if (trimmedOptions.any((option) => option.isEmpty || option.length > 100)) {
      throw ArgumentError.value(
        options,
        'options',
        'each option must be 1-100 characters',
      );
    }
    if (isQuiz &&
        (correctOptionId == null ||
            correctOptionId < 0 ||
            correctOptionId >= trimmedOptions.length)) {
      throw ArgumentError.value(correctOptionId, 'correctOptionId');
    }
    if (explanation.length > 200 || explanation.contains('\n\n\n')) {
      throw ArgumentError.value(explanation, 'explanation');
    }
    return _sendText(
      chatId: chatId,
      text: '',
      idempotencyKey: idempotencyKey,
      replyToMessageId: null,
      inputMessageContent: _inputMessagePoll(
        question: trimmedQuestion,
        options: trimmedOptions,
        isAnonymous: isAnonymous,
        allowsMultipleAnswers: allowsMultipleAnswers,
        allowsRevoting: allowsRevoting,
        isQuiz: isQuiz,
        correctOptionId: correctOptionId,
        explanation: explanation.trim(),
      ),
    );
  }

  @override
  Future<void> setPollAnswer({
    required ChatId chatId,
    required int messageId,
    required List<int> optionIds,
  }) async {
    if (messageId <= 0 || optionIds.any((id) => id < 0)) {
      throw ArgumentError('poll answer contains an invalid identifier');
    }
    await _request({
      '@type': 'setPollAnswer',
      'chat_id': chatId.value,
      'message_id': messageId,
      'option_ids': optionIds,
    });
  }

  @override
  Future<void> loadActiveStories() async {
    await _request({
      '@type': 'loadActiveStories',
      'story_list': {'@type': 'storyListMain'},
    });
  }

  @override
  Future<List<TelegramStory>> loadChatActiveStories({
    required ChatId chatId,
  }) async {
    final response = await _request({
      '@type': 'getChatActiveStories',
      'chat_id': chatId.value,
    });
    final rawStories = response['stories'];
    if (rawStories is! List<Object?>) return const [];
    final result = <TelegramStory>[];
    for (final raw in rawStories) {
      if (raw is! Map<String, dynamic>) continue;
      final storyId = _asInt(raw['story_id']);
      if (storyId == null) continue;
      try {
        result.add(await getStory(posterChatId: chatId, storyId: storyId));
      } on TdLibRequestException {
        // A story can expire between the list and getStory requests.
      }
    }
    return List<TelegramStory>.unmodifiable(result);
  }

  @override
  Future<TelegramStory> getStory({
    required ChatId posterChatId,
    required int storyId,
  }) async {
    _requirePositiveId(posterChatId.value, 'posterChatId');
    _requirePositiveId(storyId, 'storyId');
    final response = await _request({
      '@type': 'getStory',
      'story_poster_chat_id': posterChatId.value,
      'story_id': storyId,
      'only_local': false,
    });
    final story = _mapStory(response);
    if (story == null) throw const TdJsonProtocolException('story_invalid');
    return story;
  }

  @override
  Future<void> openStory({
    required ChatId posterChatId,
    required int storyId,
  }) => _sendStoryAction('openStory', posterChatId, storyId);

  @override
  Future<void> closeStory({
    required ChatId posterChatId,
    required int storyId,
  }) => _sendStoryAction('closeStory', posterChatId, storyId);

  @override
  Future<void> setStoryReaction({
    required ChatId posterChatId,
    required int storyId,
    String? reactionType,
  }) async {
    await _request({
      '@type': 'setStoryReaction',
      'story_poster_chat_id': posterChatId.value,
      'story_id': storyId,
      'reaction_type': reactionType == null
          ? null
          : {'@type': 'reactionTypeEmoji', 'emoji': reactionType},
      'update_recent_reactions': true,
    });
  }

  @override
  Future<TelegramStory> postPhotoStory({
    required ChatId chatId,
    required String filePath,
    required TelegramStoryPrivacy privacy,
    required int activePeriod,
    required bool protectContent,
    String caption = '',
  }) async {
    if (filePath.trim().isEmpty) {
      throw ArgumentError.value(filePath, 'filePath');
    }
    if (![21600, 43200, 86400, 172800].contains(activePeriod)) {
      throw ArgumentError.value(activePeriod, 'activePeriod');
    }
    final response = await _request({
      '@type': 'postStory',
      'chat_id': chatId.value,
      'content': {
        '@type': 'inputStoryContentPhoto',
        'photo': {'@type': 'inputFileLocal', 'path': filePath},
        'added_sticker_file_ids': <int>[],
      },
      'areas': null,
      'caption': _formattedText(caption),
      'music': null,
      'privacy_settings': _storyPrivacyJson(privacy),
      'album_ids': <int>[],
      'active_period': activePeriod,
      'from_story_full_id': null,
      'is_posted_to_chat_page': false,
      'protect_content': protectContent,
    });
    final story = _mapStory(response);
    if (story == null) throw const TdJsonProtocolException('story_invalid');
    return story;
  }

  @override
  Future<TelegramStory> postVideoStory({
    required ChatId chatId,
    required String filePath,
    required double durationSeconds,
    required TelegramStoryPrivacy privacy,
    required int activePeriod,
    required bool protectContent,
    String caption = '',
  }) async {
    if (filePath.trim().isEmpty || durationSeconds <= 0) {
      throw ArgumentError('video path and duration must be positive');
    }
    final response = await _request({
      '@type': 'postStory',
      'chat_id': chatId.value,
      'content': {
        '@type': 'inputStoryContentVideo',
        'video': {'@type': 'inputFileLocal', 'path': filePath},
        'added_sticker_file_ids': <int>[],
        'duration': durationSeconds,
        'cover_frame_timestamp': 0.0,
        'is_animation': false,
      },
      'areas': null,
      'caption': _formattedText(caption),
      'music': null,
      'privacy_settings': _storyPrivacyJson(privacy),
      'album_ids': <int>[],
      'active_period': activePeriod,
      'from_story_full_id': null,
      'is_posted_to_chat_page': false,
      'protect_content': protectContent,
    });
    final story = _mapStory(response);
    if (story == null) throw const TdJsonProtocolException('story_invalid');
    return story;
  }

  @override
  Future<TelegramSecretChat> createNewSecretChat({required int userId}) async {
    _requirePositiveId(userId, 'userId');
    final response = await _request({
      '@type': 'createNewSecretChat',
      'user_id': userId,
    });
    return _loadSecretChatFromChat(response);
  }

  @override
  Future<TelegramSecretChat> acceptSecretChat({
    required int secretChatId,
  }) async {
    _requirePositiveId(secretChatId, 'secretChatId');
    final response = await _request({
      '@type': 'createSecretChat',
      'secret_chat_id': secretChatId,
    });
    return _loadSecretChatFromChat(response);
  }

  @override
  Future<void> closeSecretChat({required int secretChatId}) async {
    _requirePositiveId(secretChatId, 'secretChatId');
    await _request({
      '@type': 'closeSecretChat',
      'secret_chat_id': secretChatId,
    });
  }

  @override
  Future<void> setMessageTtl({
    required int chatId,
    required int seconds,
  }) async {
    _requirePositiveId(chatId.abs(), 'chatId');
    if (seconds < 0 || seconds > 365 * 86400) {
      throw ArgumentError.value(seconds, 'seconds');
    }
    await _request({
      '@type': 'setChatMessageAutoDeleteTime',
      'chat_id': chatId,
      'message_auto_delete_time': seconds,
    });
  }

  @override
  Future<void> sendInvoice({
    required ChatId chatId,
    required TelegramInvoiceDraft invoice,
  }) async {
    if (invoice.title.isEmpty || invoice.title.length > 32) {
      throw ArgumentError.value(invoice.title, 'title');
    }
    if (invoice.description.length > 255 || invoice.currency.length != 3) {
      throw ArgumentError('invalid Telegram invoice metadata');
    }
    await _sendText(
      chatId: chatId,
      text: '',
      idempotencyKey:
          'invoice-${chatId.value}-${base64UrlEncode(invoice.payload)}',
      replyToMessageId: null,
      inputMessageContent: {
        '@type': 'inputMessageInvoice',
        'invoice': {
          '@type': 'invoice',
          'currency': invoice.currency,
          'price_parts': [
            for (final part in invoice.priceParts)
              {
                '@type': 'labeledPricePart',
                'label': part.label,
                'amount': part.amount,
              },
          ],
          'subscription_period': 0,
          'max_tip_amount': 0,
          'suggested_tip_amounts': <int>[],
          'recurring_payment_terms_of_service_url': '',
          'terms_of_service_url': '',
          'is_test': false,
          'need_name': false,
          'need_phone_number': false,
          'need_email_address': false,
          'need_shipping_address': false,
          'send_phone_number_to_provider': false,
          'send_email_address_to_provider': false,
          'is_flexible': false,
        },
        'title': invoice.title,
        'description': invoice.description,
        'photo_url': invoice.photoUrl,
        'photo_size': invoice.photoSize,
        'photo_width': invoice.photoWidth,
        'photo_height': invoice.photoHeight,
        'payload': base64Encode(invoice.payload),
        'provider_token': invoice.providerToken,
        'provider_data': invoice.providerData,
        'start_parameter': invoice.startParameter,
        'paid_media': null,
        'paid_media_caption': _formattedText(''),
      },
    );
  }

  @override
  Future<TelegramPaymentForm> getPaymentForm({
    required ChatId chatId,
    required int messageId,
  }) async {
    _requirePositiveId(chatId.value, 'chatId');
    _requirePositiveId(messageId, 'messageId');
    final response = await _request({
      '@type': 'getPaymentForm',
      'input_invoice': {
        '@type': 'inputInvoiceMessage',
        'chat_id': chatId.value,
        'message_id': messageId,
      },
      'theme': null,
    });
    final type = response['type'];
    if (type is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('payment_form_type_invalid');
    }
    return TelegramPaymentForm(
      id: _asInt(response['id']) ?? 0,
      sellerBotUserId: _asInt(response['seller_bot_user_id']) ?? 0,
      kind: _asString(type['@type']),
      starCount: _asInt(type['star_count']) ?? 0,
      providerUrl: type['payment_provider'] is Map<String, dynamic>
          ? _nonEmptyString(
                  (type['payment_provider'] as Map<String, dynamic>)['url'],
                ) ??
                _nonEmptyString(
                  (type['payment_provider']
                      as Map<String, dynamic>)['tokenize_url'],
                )
          : null,
    );
  }

  @override
  Future<TelegramPaymentResult> submitPaymentForm({
    required ChatId chatId,
    required int messageId,
    required int paymentFormId,
    TelegramPaymentCredentials? credentials,
    String orderInfoId = '',
    String shippingOptionId = '',
    int tipAmount = 0,
  }) async {
    _requirePositiveId(chatId.value, 'chatId');
    _requirePositiveId(messageId, 'messageId');
    _requirePositiveId(paymentFormId, 'paymentFormId');
    if (tipAmount < 0) throw ArgumentError.value(tipAmount, 'tipAmount');
    final response = await _request({
      '@type': 'sendPaymentForm',
      'input_invoice': {
        '@type': 'inputInvoiceMessage',
        'chat_id': chatId.value,
        'message_id': messageId,
      },
      'payment_form_id': paymentFormId,
      'order_info_id': orderInfoId,
      'shipping_option_id': shippingOptionId,
      'credentials': credentials == null
          ? null
          : switch (credentials.kind) {
              'saved' => {
                '@type': 'inputCredentialsSaved',
                'saved_credentials_id': credentials.data,
              },
              'new' => {
                '@type': 'inputCredentialsNew',
                'data': credentials.data,
                'allow_save': credentials.allowSave,
              },
              'applePay' => {
                '@type': 'inputCredentialsApplePay',
                'data': credentials.data,
              },
              'googlePay' => {
                '@type': 'inputCredentialsGooglePay',
                'data': credentials.data,
              },
              _ => throw ArgumentError.value(credentials.kind, 'kind'),
            },
      'tip_amount': tipAmount,
    });
    return TelegramPaymentResult(
      success: response['success'] == true,
      verificationUrl: _asString(response['verification_url']),
    );
  }

  @override
  Future<List<TelegramStarPaymentOption>> getStarPaymentOptions() async {
    final response = await _request({'@type': 'getStarPaymentOptions'});
    final options = response['options'];
    if (options is! List<Object?>) return const [];
    return List<TelegramStarPaymentOption>.unmodifiable(
      options.whereType<Map<String, dynamic>>().map(
        (option) => TelegramStarPaymentOption(
          currency: _asString(option['currency']),
          amount: _asInt(option['amount']) ?? 0,
          starCount: _asInt(option['star_count']) ?? 0,
          storeProductId: _asString(option['store_product_id']),
          isAdditional: option['is_additional'] == true,
        ),
      ),
    );
  }

  @override
  Future<int> createCall({
    required int userId,
    required TelegramCallProtocol protocol,
    bool isVideo = false,
  }) async {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    final response = await _request({
      '@type': 'createCall',
      'user_id': userId,
      'protocol': _callProtocolJson(protocol),
      'is_video': isVideo,
    });
    return _asInt(response['id']) ??
        (throw StateError('TDLib createCall returned no call id'));
  }

  @override
  Future<TelegramCallAvailability> getCallAvailability({
    required int userId,
  }) async {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    final fullInfo = await _request({
      '@type': 'getUserFullInfo',
      'user_id': userId,
    });
    final canBeCalled = fullInfo['can_be_called'];
    if (canBeCalled is bool) {
      return canBeCalled
          ? TelegramCallAvailability.allowed
          : TelegramCallAvailability.restricted;
    }
    return TelegramCallAvailability.unknown;
  }

  @override
  Future<void> acceptCall({
    required int callId,
    required TelegramCallProtocol protocol,
  }) async {
    await _request({
      '@type': 'acceptCall',
      'call_id': callId,
      'protocol': _callProtocolJson(protocol),
    });
  }

  @override
  Future<void> sendCallSignalingData({
    required int callId,
    required List<int> data,
  }) async {
    if (callId <= 0 ||
        !TelegramCallsSignalingPolicy.acceptsDecodedLength(data.length) ||
        data.any((value) => value < 0 || value > 255)) {
      throw ArgumentError('call signaling data contains an invalid value');
    }
    await _request({
      '@type': 'sendCallSignalingData',
      'call_id': callId,
      'data': base64Encode(data),
    });
  }

  @override
  Future<void> discardCall({
    required int callId,
    bool isDisconnected = false,
    String inviteLink = '',
    int durationSeconds = 0,
    bool isVideo = false,
    int connectionId = 0,
  }) async {
    await _request({
      '@type': 'discardCall',
      'call_id': callId,
      'is_disconnected': isDisconnected,
      'invite_link': inviteLink,
      'duration': durationSeconds,
      'is_video': isVideo,
      'connection_id': connectionId,
    });
  }

  @override
  Future<TelegramCallbackQueryAnswer> getCallbackQueryAnswer({
    required ChatId chatId,
    required int messageId,
    required List<int> data,
  }) async {
    if (messageId <= 0 || data.any((value) => value < 0 || value > 255)) {
      throw ArgumentError('callback query contains invalid data');
    }
    final response = await _request({
      '@type': 'getCallbackQueryAnswer',
      'chat_id': chatId.value,
      'message_id': messageId,
      'payload': {
        '@type': 'callbackQueryPayloadData',
        'data': base64Encode(data),
      },
    });
    final text = _asString(response['text']);
    final url = _nonEmptyString(response['url']);
    return TelegramCallbackQueryAnswer(
      text: text,
      showAlert: response['show_alert'] == true,
      url: url,
    );
  }

  @override
  Future<Uri> openWebApp({
    required ChatId chatId,
    required int botUserId,
    required String url,
  }) async {
    final requested = Uri.tryParse(url);
    if (requested == null ||
        requested.scheme != 'https' ||
        requested.host.isEmpty) {
      throw ArgumentError('Web Apps require an HTTPS URL');
    }
    final response = await _request({
      '@type': 'openWebApp',
      'chat_id': chatId.value,
      'bot_user_id': botUserId,
      'url': url,
      'parameters': {
        '@type': 'webAppOpenParameters',
        'theme': null,
        'application_name': 'Crossgram',
        'mode': {'@type': 'webAppOpenModeFullSize'},
      },
    });
    final webAppUrl = response['url'];
    final value = webAppUrl is Map<String, dynamic>
        ? _nonEmptyString(webAppUrl['url'])
        : null;
    final resolved = Uri.tryParse(value ?? '');
    if (resolved == null ||
        resolved.scheme != 'https' ||
        resolved.host != requested.host) {
      throw const TdJsonProtocolException('web_app_url_policy_rejected');
    }
    return resolved;
  }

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
      debugPrint(
        '[Sanovabase TDLib] request=${error.requestType} failed; '
        'code=${error.code}; reason=${_safeDiagnosticMessage(error.message)}',
      );
      _setAuthorizationState(
        TelegramAuthorizationFailure(
          code: error.code,
          diagnosticCode: _authorizationDiagnosticCode(error),
        ),
      );
    } on Object catch (error) {
      debugPrint(
        '[Sanovabase TDLib] authorization initialization failed; '
        'errorType=${error.runtimeType}',
      );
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
    final userId = _requiredInt(response, 'id');
    _ownUserId = userId;
    return TelegramAccount(
      userId: userId,
      displayName: '$firstName $lastName'.trim(),
    );
  }

  @override
  Future<void> updateMyProfile({
    required String firstName,
    required String lastName,
    required String bio,
  }) async {
    final normalizedFirstName = firstName.trim();
    final normalizedLastName = lastName.trim();
    final normalizedBio = bio.trim();
    if (normalizedFirstName.isEmpty) {
      throw const TdJsonProtocolException('first_name_required');
    }
    await _request({
      '@type': 'setName',
      'first_name': normalizedFirstName,
      'last_name': normalizedLastName,
    });
    await _request({'@type': 'setBio', 'bio': normalizedBio});
  }

  @override
  Future<List<TelegramActiveSession>> loadActiveSessions() async {
    final response = await _request({'@type': 'getActiveSessions'});
    final rawSessions = response['sessions'];
    if (rawSessions is! List<Object?>) return const [];
    final sessions = <TelegramActiveSession>[];
    for (final raw in rawSessions) {
      if (raw is! Map<String, dynamic>) continue;
      final id = _asInt(raw['id']);
      if (id == null || id <= 0) continue;
      sessions.add(
        TelegramActiveSession(
          id: id,
          applicationName: _asString(raw['application_name']),
          applicationVersion: _asString(raw['application_version']),
          deviceModel: _asString(raw['device_model']),
          platform: _asString(raw['platform']),
          systemVersion: _asString(raw['system_version']),
          lastActiveUnixSeconds: _asInt(raw['last_active_date']) ?? 0,
          isCurrent: raw['is_current'] == true,
          ipAddress: _nonEmptyString(raw['ip']),
          country: _nonEmptyString(raw['country']),
        ),
      );
    }
    sessions.sort((a, b) {
      if (a.isCurrent != b.isCurrent) return a.isCurrent ? -1 : 1;
      return b.lastActiveUnixSeconds.compareTo(a.lastActiveUnixSeconds);
    });
    return List.unmodifiable(sessions);
  }

  @override
  Future<void> terminateSession({required int sessionId}) async {
    _requirePositiveId(sessionId, 'sessionId');
    await _request({'@type': 'terminateSession', 'session_id': sessionId});
  }

  @override
  Future<TelegramUserPresence?> getUserPresence(int userId) async {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    final user = await _request({'@type': 'getUser', 'user_id': userId});
    final status = user['status'];
    if (status is! Map<String, dynamic>) return null;
    return _mapUserPresence(status);
  }

  @override
  Future<TelegramPeerProfile> getPeerProfile({
    int? chatId,
    int? userId,
    String? username,
  }) async {
    if (chatId != null) return _getChatPeerProfile(chatId);
    if (userId != null) return _getUserPeerProfile(userId);
    final normalized = username?.replaceFirst(RegExp(r'^@'), '').trim();
    if (normalized == null ||
        !RegExp(r'^[A-Za-z0-9_]{5,32}$').hasMatch(normalized)) {
      throw ArgumentError.value(username, 'username');
    }
    final chat = await _request({
      '@type': 'searchPublicChat',
      'username': normalized,
    });
    final resolvedChatId = _asInt(chat['id']);
    final type = chat['type'];
    if (resolvedChatId == null || type is! Map<String, dynamic>) {
      throw const TelegramPeerProfileUnavailable();
    }
    switch (type['@type']) {
      case 'chatTypePrivate':
        final resolvedUserId = _asInt(type['user_id']);
        if (resolvedUserId == null) {
          throw const TelegramPeerProfileUnavailable();
        }
        return _getUserPeerProfile(resolvedUserId);
      case 'chatTypeBasicGroup':
        return _getGroupPeerProfile(
          chat: chat,
          chatId: resolvedChatId,
          kind: TelegramPeerProfileKind.basicGroup,
          requestedUsername: normalized,
          basicGroupId: _asInt(type['basic_group_id']),
        );
      case 'chatTypeSupergroup':
        return _getGroupPeerProfile(
          chat: chat,
          chatId: resolvedChatId,
          kind: type['is_channel'] == true
              ? TelegramPeerProfileKind.channel
              : TelegramPeerProfileKind.supergroup,
          requestedUsername: normalized,
          supergroupId: _asInt(type['supergroup_id']),
        );
      default:
        throw const TelegramPeerProfileUnavailable();
    }
  }

  Future<TelegramPeerProfile> _getChatPeerProfile(int chatId) async {
    if (chatId == 0) throw ArgumentError.value(chatId, 'chatId');
    final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
    final type = chat['type'];
    if (type is! Map<String, dynamic>) {
      throw const TelegramPeerProfileUnavailable();
    }
    switch (type['@type']) {
      case 'chatTypePrivate':
        final userId = _asInt(type['user_id']);
        if (userId == null) throw const TelegramPeerProfileUnavailable();
        return _getUserPeerProfile(userId);
      case 'chatTypeBasicGroup':
        return _getGroupPeerProfile(
          chat: chat,
          chatId: chatId,
          kind: TelegramPeerProfileKind.basicGroup,
          basicGroupId: _asInt(type['basic_group_id']),
        );
      case 'chatTypeSupergroup':
        return _getGroupPeerProfile(
          chat: chat,
          chatId: chatId,
          kind: type['is_channel'] == true
              ? TelegramPeerProfileKind.channel
              : TelegramPeerProfileKind.supergroup,
          supergroupId: _asInt(type['supergroup_id']),
        );
      default:
        throw const TelegramPeerProfileUnavailable();
    }
  }

  Future<TelegramPeerProfile> _getUserPeerProfile(int userId) async {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    final user = await _request({'@type': 'getUser', 'user_id': userId});
    final fullInfo = await _request({
      '@type': 'getUserFullInfo',
      'user_id': userId,
    });
    final usernames = user['usernames'];
    final activeUsernames = usernames is Map<String, dynamic>
        ? usernames['active_usernames']
        : null;
    final activeUsername = activeUsernames is List && activeUsernames.isNotEmpty
        ? _nonEmptyString(activeUsernames.first)
        : null;
    final legacyUsername = _nonEmptyString(user['username']);
    final photo = user['profile_photo'];
    final smallPhoto = photo is Map<String, dynamic> ? photo['small'] : null;
    final photoLocal = smallPhoto is Map<String, dynamic>
        ? smallPhoto['local']
        : null;
    final photoPath =
        photoLocal is Map<String, dynamic> &&
            photoLocal['is_downloading_completed'] == true
        ? _nonEmptyString(photoLocal['path'])
        : _senderAvatarPaths[(TelegramSenderKind.user, userId)];
    final firstName = _asString(user['first_name']).trim();
    final lastName = _asString(user['last_name']).trim();
    final displayName = '$firstName $lastName'.trim();
    return TelegramPeerProfile(
      peerId: userId,
      title: displayName.isEmpty
          ? activeUsername ?? 'Telegram user'
          : displayName,
      kind: TelegramPeerProfileKind.user,
      username: activeUsername ?? legacyUsername,
      phoneNumber: _nonEmptyString(user['phone_number']),
      description: _nonEmptyString(fullInfo['bio']),
      avatarLocalPath: photoPath,
      presence: user['status'] is Map<String, dynamic>
          ? _mapUserPresence(user['status'] as Map<String, dynamic>)
          : null,
    );
  }

  Future<TelegramPeerProfile> _getGroupPeerProfile({
    required Map<String, dynamic> chat,
    required int chatId,
    required TelegramPeerProfileKind kind,
    String? requestedUsername,
    int? basicGroupId,
    int? supergroupId,
  }) async {
    final supergroup = supergroupId == null
        ? null
        : await _request({
            '@type': 'getSupergroup',
            'supergroup_id': supergroupId,
          });
    final fullInfo = switch (kind) {
      TelegramPeerProfileKind.basicGroup when basicGroupId != null =>
        await _request({
          '@type': 'getBasicGroupFullInfo',
          'basic_group_id': basicGroupId,
        }),
      TelegramPeerProfileKind.supergroup || TelegramPeerProfileKind.channel
          when supergroupId != null =>
        await _request({
          '@type': 'getSupergroupFullInfo',
          'supergroup_id': supergroupId,
        }),
      _ => throw const TelegramPeerProfileUnavailable(),
    };
    final smallPhoto = _chatSmallPhoto(chat);
    final photoPath = smallPhoto == null
        ? null
        : _localFilePath(smallPhoto['local']);
    final usernames = supergroup?['usernames'] ?? chat['usernames'];
    final activeUsernames = usernames is Map<String, dynamic>
        ? usernames['active_usernames']
        : null;
    final username = activeUsernames is List && activeUsernames.isNotEmpty
        ? _nonEmptyString(activeUsernames.first)
        : _nonEmptyString(chat['username']) ?? requestedUsername;
    final groupMembers = fullInfo['members'];
    final fullInfoMemberCount =
        _asInt(fullInfo['member_count']) ??
        (groupMembers is List ? groupMembers.length : null);
    return TelegramPeerProfile(
      peerId: chatId,
      title: _nonEmptyString(chat['title']) ?? 'Telegram chat',
      kind: kind,
      username: username,
      description: _nonEmptyString(fullInfo['description']),
      avatarLocalPath: photoPath ?? _chatSummaries[chatId]?.avatarLocalPath,
      memberCount:
          fullInfoMemberCount ??
          _asInt(supergroup?['member_count']) ??
          _asInt(chat['member_count']),
    );
  }

  Map<String, dynamic>? _chatSmallPhoto(Map<String, dynamic> chat) {
    final photo = chat['photo'];
    final small = photo is Map<String, dynamic> ? photo['small'] : null;
    return small is Map<String, dynamic> ? small : null;
  }

  String? _localFilePath(Object? local) {
    if (local is Map<String, dynamic> &&
        local['is_downloading_completed'] == true) {
      return _nonEmptyString(local['path']);
    }
    return null;
  }

  @override
  Future<TelegramChatMemberInfo> getChatMemberInfo({
    required ChatId chatId,
    required TelegramMessageSender sender,
  }) async {
    final memberId = sender.kind == TelegramSenderKind.user
        ? {'@type': 'messageSenderUser', 'user_id': sender.id}
        : {'@type': 'messageSenderChat', 'chat_id': sender.id};
    final member = await _request({
      '@type': 'getChatMember',
      'chat_id': chatId.value,
      'member_id': memberId,
    });
    final status = member['status'];
    if (status is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('member_status_missing');
    }
    final role = switch (status['@type']) {
      'chatMemberStatusCreator' => TelegramChatMemberRole.owner,
      'chatMemberStatusAdministrator' => TelegramChatMemberRole.administrator,
      'chatMemberStatusMember' => TelegramChatMemberRole.member,
      'chatMemberStatusRestricted' => TelegramChatMemberRole.restricted,
      'chatMemberStatusLeft' => TelegramChatMemberRole.left,
      'chatMemberStatusBanned' => TelegramChatMemberRole.banned,
      _ => TelegramChatMemberRole.unknown,
    };
    final customTitle = _nonEmptyString(status['custom_title']);
    return TelegramChatMemberInfo(role: role, customTitle: customTitle);
  }

  @override
  Future<List<TelegramChatMemberSummary>> loadChatMembers({
    required ChatId chatId,
    int limit = 50,
  }) async {
    final boundedLimit = limit.clamp(1, 200);
    final chat = await _request({'@type': 'getChat', 'chat_id': chatId.value});
    final type = chat['type'];
    if (type is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('chat_type_missing');
    }
    final supergroupId = _asInt(type['supergroup_id']);
    final memberIds = <int>[];
    if (supergroupId != null) {
      final response = await _request({
        '@type': 'getSupergroupMembers',
        'supergroup_id': supergroupId,
        'filter': null,
        'offset': 0,
        'limit': boundedLimit,
      });
      final members = response['members'];
      if (members is List<Object?>) {
        for (final raw in members) {
          if (raw is! Map<String, dynamic>) continue;
          final memberId = raw['member_id'];
          if (memberId is Map<String, dynamic> &&
              memberId['@type'] == 'messageSenderUser') {
            final userId = _asInt(memberId['user_id']);
            if (userId != null) memberIds.add(userId);
          }
        }
      }
    } else {
      final basicGroupId = _asInt(type['basic_group_id']);
      if (basicGroupId == null) {
        throw const TdJsonProtocolException('chat_members_unsupported');
      }
      final response = await _request({
        '@type': 'getBasicGroupFullInfo',
        'basic_group_id': basicGroupId,
      });
      final members = response['members'];
      if (members is List<Object?>) {
        for (final raw in members.take(boundedLimit)) {
          if (raw is! Map<String, dynamic>) continue;
          final memberId = raw['member_id'];
          final userId = memberId is Map<String, dynamic>
              ? _asInt(memberId['user_id'])
              : _asInt(raw['user_id']);
          if (userId != null) memberIds.add(userId);
        }
      }
    }
    final summaries = <TelegramChatMemberSummary>[];
    for (final userId in memberIds) {
      final user = await _request({'@type': 'getUser', 'user_id': userId});
      final firstName = _asString(user['first_name']);
      final lastName = _asString(user['last_name']);
      final username = _userUsername(user);
      final member = await _request({
        '@type': 'getChatMember',
        'chat_id': chatId.value,
        'member_id': {'@type': 'messageSenderUser', 'user_id': userId},
      });
      final status = member['status'];
      summaries.add(
        TelegramChatMemberSummary(
          userId: userId,
          displayName: '$firstName $lastName'.trim(),
          username: username,
          role: status is Map<String, dynamic>
              ? _chatMemberRole(status)
              : TelegramChatMemberRole.unknown,
        ),
      );
    }
    return List<TelegramChatMemberSummary>.unmodifiable(summaries);
  }

  @override
  Future<bool> canManageChatMembers({required ChatId chatId}) async {
    final ownUserId = _ownUserId ?? (await getMe()).userId;
    final member = await _request({
      '@type': 'getChatMember',
      'chat_id': chatId.value,
      'member_id': {'@type': 'messageSenderUser', 'user_id': ownUserId},
    });
    final status = member['status'];
    if (status is! Map<String, dynamic>) return false;
    if (status['@type'] == 'chatMemberStatusCreator') return true;
    if (status['@type'] != 'chatMemberStatusAdministrator') return false;
    final rights = status['rights'];
    return rights is Map<String, dynamic> &&
        rights['can_restrict_members'] == true;
  }

  @override
  Future<bool> canPromoteChatMembers({required ChatId chatId}) async {
    final ownUserId = _ownUserId ?? (await getMe()).userId;
    final member = await _request({
      '@type': 'getChatMember',
      'chat_id': chatId.value,
      'member_id': {'@type': 'messageSenderUser', 'user_id': ownUserId},
    });
    final status = member['status'];
    if (status is! Map<String, dynamic>) return false;
    if (status['@type'] == 'chatMemberStatusCreator') return true;
    if (status['@type'] != 'chatMemberStatusAdministrator') return false;
    final rights = status['rights'];
    return rights is Map<String, dynamic> &&
        rights['can_promote_members'] == true;
  }

  @override
  Future<void> banChatMember({required ChatId chatId, required int userId}) {
    return _setChatMemberStatus(
      chatId: chatId,
      userId: userId,
      status: const {'@type': 'chatMemberStatusBanned', 'banned_until_date': 0},
    );
  }

  @override
  Future<void> unbanChatMember({required ChatId chatId, required int userId}) {
    return _setChatMemberStatus(
      chatId: chatId,
      userId: userId,
      status: const {'@type': 'chatMemberStatusMember'},
    );
  }

  @override
  Future<void> restrictChatMember({
    required ChatId chatId,
    required int userId,
  }) {
    return _setChatMemberStatus(
      chatId: chatId,
      userId: userId,
      status: const {
        '@type': 'chatMemberStatusRestricted',
        'is_member': true,
        'restricted_until_date': 0,
        'permissions': {
          '@type': 'chatPermissions',
          'can_send_basic_messages': false,
          'can_send_audios': false,
          'can_send_documents': false,
          'can_send_photos': false,
          'can_send_videos': false,
          'can_send_video_notes': false,
          'can_send_voice_notes': false,
          'can_send_polls': false,
          'can_send_other_messages': false,
          'can_add_web_page_previews': false,
          'can_change_info': false,
          'can_invite_users': false,
          'can_pin_messages': false,
          'can_create_topics': false,
        },
      },
    );
  }

  @override
  Future<void> unrestrictChatMember({
    required ChatId chatId,
    required int userId,
  }) {
    return _setChatMemberStatus(
      chatId: chatId,
      userId: userId,
      status: const {'@type': 'chatMemberStatusMember'},
    );
  }

  @override
  Future<void> promoteChatMember({
    required ChatId chatId,
    required int userId,
    required TelegramChatMemberAdminRights rights,
    String customTitle = '',
  }) {
    return _setChatMemberStatus(
      chatId: chatId,
      userId: userId,
      status: {
        '@type': 'chatMemberStatusAdministrator',
        'can_be_edited': true,
        'rights': rights.toTdlib(),
        'custom_title': customTitle.trim(),
        'is_anonymous': false,
      },
    );
  }

  @override
  Future<void> demoteChatMember({required ChatId chatId, required int userId}) {
    return _setChatMemberStatus(
      chatId: chatId,
      userId: userId,
      status: const {'@type': 'chatMemberStatusMember'},
    );
  }

  @override
  Future<bool> canManageInviteLinks({required ChatId chatId}) async {
    final ownUserId = _ownUserId ?? (await getMe()).userId;
    final member = await _request({
      '@type': 'getChatMember',
      'chat_id': chatId.value,
      'member_id': {'@type': 'messageSenderUser', 'user_id': ownUserId},
    });
    final status = member['status'];
    if (status is! Map<String, dynamic>) return false;
    if (status['@type'] == 'chatMemberStatusCreator') return true;
    if (status['@type'] != 'chatMemberStatusAdministrator') return false;
    final rights = status['rights'];
    return rights is Map<String, dynamic> && rights['can_invite_users'] == true;
  }

  @override
  Future<List<TelegramChatInviteLink>> loadInviteLinks({
    required ChatId chatId,
    int limit = 20,
  }) async {
    final ownUserId = _ownUserId ?? (await getMe()).userId;
    final response = await _request({
      '@type': 'getChatInviteLinks',
      'chat_id': chatId.value,
      'creator_user_id': ownUserId,
      'is_revoked': false,
      'limit': limit.clamp(1, 100),
      'offset_date': 0,
      'offset_invite_link': '',
    });
    final rawLinks = response['invite_links'];
    if (rawLinks is! List<Object?>) {
      throw const TdJsonProtocolException('invite_links_not_list');
    }
    return List<TelegramChatInviteLink>.unmodifiable(
      rawLinks.whereType<Map<String, dynamic>>().map(_mapInviteLink),
    );
  }

  @override
  Future<TelegramChatInviteLink> createInviteLink({
    required ChatId chatId,
    String name = '',
    int memberLimit = 0,
    bool createsJoinRequest = false,
  }) async {
    final response = await _request({
      '@type': 'createChatInviteLink',
      'chat_id': chatId.value,
      'name': name.trim(),
      'expiration_date': 0,
      'member_limit': memberLimit.clamp(0, 99999),
      'creates_join_request': createsJoinRequest,
    });
    return _mapInviteLink(response);
  }

  @override
  Future<void> revokeInviteLink({
    required ChatId chatId,
    required String inviteLink,
  }) async {
    await _request({
      '@type': 'revokeChatInviteLink',
      'chat_id': chatId.value,
      'invite_link': inviteLink,
    });
  }

  @override
  Future<List<TelegramChatJoinRequest>> loadJoinRequests({
    required ChatId chatId,
    int limit = 50,
  }) async {
    final response = await _request({
      '@type': 'getChatJoinRequests',
      'chat_id': chatId.value,
      'invite_link': null,
      'query': '',
      'offset_request': null,
      'limit': limit.clamp(1, 100),
    });
    final rawRequests = response['requests'];
    if (rawRequests is! List<Object?>) {
      throw const TdJsonProtocolException('join_requests_not_list');
    }
    final requests = <TelegramChatJoinRequest>[];
    for (final raw in rawRequests) {
      if (raw is! Map<String, dynamic>) continue;
      final userId = _asInt(raw['user_id']);
      if (userId == null) continue;
      final user = await _request({'@type': 'getUser', 'user_id': userId});
      final firstName = _asString(user['first_name']);
      final lastName = _asString(user['last_name']);
      requests.add(
        TelegramChatJoinRequest(
          userId: userId,
          displayName: '$firstName $lastName'.trim(),
          dateUnixSeconds: _asInt(raw['date']) ?? 0,
          bio: _nonEmptyString(raw['bio']),
          inviteLink: _nonEmptyString(raw['invite_link']),
        ),
      );
    }
    return List<TelegramChatJoinRequest>.unmodifiable(requests);
  }

  @override
  Future<void> processJoinRequest({
    required ChatId chatId,
    required int userId,
    required bool approve,
  }) async {
    await _request({
      '@type': 'processChatJoinRequest',
      'chat_id': chatId.value,
      'user_id': userId,
      'approve': approve,
    });
  }

  static TelegramChatInviteLink _mapInviteLink(Map<String, dynamic> raw) =>
      TelegramChatInviteLink(
        link: _asString(raw['invite_link']),
        name: _asString(raw['name']),
        memberLimit: _asInt(raw['member_limit']) ?? 0,
        createsJoinRequest: raw['creates_join_request'] == true,
        isRevoked: raw['is_revoked'] == true,
      );

  Future<void> _setChatMemberStatus({
    required ChatId chatId,
    required int userId,
    required Map<String, Object?> status,
  }) async {
    await _request({
      '@type': 'setChatMemberStatus',
      'chat_id': chatId.value,
      'member_id': {'@type': 'messageSenderUser', 'user_id': userId},
      'status': status,
    });
  }

  @override
  Future<TelegramChatSendCapabilities> getChatSendCapabilities(
    ChatId chatId,
  ) async {
    final chat = await _request({'@type': 'getChat', 'chat_id': chatId.value});
    final type = chat['type'];
    if (type is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('chat_type_missing');
    }
    final kind = _mapChatKind(type);
    if (kind == TelegramChatKind.privateChat) {
      return const TelegramChatSendCapabilities.allAllowed();
    }
    if (kind == null) {
      throw const TdJsonProtocolException('chat_type_unsupported');
    }
    final userId = _ownUserId ?? (await getMe()).userId;
    final member = await _request({
      '@type': 'getChatMember',
      'chat_id': chatId.value,
      'member_id': {'@type': 'messageSenderUser', 'user_id': userId},
    });
    final status = member['status'];
    if (status is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('member_status_missing');
    }
    switch (status['@type']) {
      case 'chatMemberStatusCreator':
        return const TelegramChatSendCapabilities.allAllowed();
      case 'chatMemberStatusAdministrator':
        if (kind != TelegramChatKind.channel) {
          return const TelegramChatSendCapabilities.allAllowed();
        }
        final rights = status['rights'];
        final canPost =
            rights is Map<String, dynamic> &&
            rights['can_post_messages'] == true;
        return _uniformSendCapabilities(canPost);
      case 'chatMemberStatusMember':
        if (kind == TelegramChatKind.channel) {
          return _uniformSendCapabilities(false);
        }
        return _permissionsFromTdlib(chat['permissions']);
      case 'chatMemberStatusRestricted':
        if (status['is_member'] != true) {
          return _uniformSendCapabilities(false);
        }
        return _permissionsFromTdlib(status['permissions']);
      case 'chatMemberStatusLeft':
      case 'chatMemberStatusBanned':
        return _uniformSendCapabilities(false);
      default:
        throw const TdJsonProtocolException('member_status_unsupported');
    }
  }

  static TelegramChatSendCapabilities _uniformSendCapabilities(bool allowed) =>
      TelegramChatSendCapabilities(
        canSendText: allowed,
        canSendPhoto: allowed,
        canSendVideo: allowed,
        canSendDocument: allowed,
        canSendAudio: allowed,
        canSendVoiceNote: allowed,
      );

  static TelegramChatSendCapabilities _permissionsFromTdlib(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const TdJsonProtocolException('chat_permissions_missing');
    }
    return TelegramChatSendCapabilities(
      canSendText: value['can_send_basic_messages'] == true,
      canSendPhoto: value['can_send_photos'] == true,
      canSendVideo: value['can_send_videos'] == true,
      canSendDocument: value['can_send_documents'] == true,
      canSendAudio: value['can_send_audios'] == true,
      canSendVoiceNote: value['can_send_voice_notes'] == true,
    );
  }

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) async {
    if (limit <= 0 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 100');
    }
    final savedMessages = await _ensureSavedMessagesChat();
    final result = <TelegramChatSummary>[];
    final seenChatIds = <int>{};
    final avatarFiles = <int>{};
    for (final list in const [
      (type: 'chatListMain', archived: false),
      (type: 'chatListArchive', archived: true),
    ]) {
      if (!_exhaustedChatLists.contains(list.type)) {
        try {
          await _request({
            '@type': 'loadChats',
            'chat_list': {'@type': list.type},
            'limit': limit,
          });
        } on TdLibRequestException catch (error) {
          if (error.code != 404) rethrow;
          _exhaustedChatLists.add(list.type);
        }
      }
      final queryLimit = (_chatListQueryLimits[list.type] ?? 0) + limit;
      _chatListQueryLimits[list.type] = queryLimit;
      final chats = await _request({
        '@type': 'getChats',
        'chat_list': {'@type': list.type},
        'limit': queryLimit,
      });
      final chatIds = chats['chat_ids'];
      if (chatIds is! List<Object?>) {
        throw const TdJsonProtocolException('chat_ids_not_list');
      }
      final ids = <int>[];
      for (final rawChatId in chatIds) {
        final chatId = _asInt(rawChatId);
        if (chatId == null) {
          throw const TdJsonProtocolException('chat_id_not_integer');
        }
        ids.add(chatId);
      }
      final hydrated = List<TelegramChatSummary?>.filled(ids.length, null);
      var nextIndex = 0;
      Future<void> hydrateNextChat() async {
        while (true) {
          final index = nextIndex++;
          if (index >= ids.length) return;
          final chatId = ids[index];
          if (!seenChatIds.add(chatId)) continue;
          var summary = _chatSummaries[chatId];
          Map<String, dynamic>? chat;
          if (summary == null || summary.isArchived != list.archived) {
            chat = await _request({'@type': 'getChat', 'chat_id': chatId});
            summary = _mapChatSummary(chat, fallbackArchived: list.archived);
            if (summary != null) {
              _chatSummaries[chatId] = summary;
              _scheduleMemberCountLookup(chatId, chat['type']);
            }
          }
          if (summary == null) continue;
          hydrated[index] = summary;
          _updates.add(TelegramChatSummaryUpdate(summary));
          if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
            avatarFiles.add(summary.avatarFileId!);
          }
        }
      }

      await Future.wait(
        List<Future<void>>.generate(
          ids.length < 12 ? ids.length : 12,
          (_) => hydrateNextChat(),
        ),
      );
      result.addAll(hydrated.whereType<TelegramChatSummary>());
    }
    if (savedMessages != null &&
        !seenChatIds.contains(savedMessages.chatId.value)) {
      result.insert(0, savedMessages);
      _updates.add(TelegramChatSummaryUpdate(savedMessages));
    }
    for (final fileId in avatarFiles) {
      _downloadFileInBackground(fileId);
    }
    return result;
  }

  @override
  Future<List<TelegramChatSummary>> loadFolderChats({
    required int folderId,
    required int limit,
  }) async {
    if (folderId <= 0 || limit <= 0 || limit > 100) {
      throw ArgumentError('folderId and limit are out of range');
    }
    final listKey = 'chatListFolder:$folderId';
    if (!_exhaustedChatLists.contains(listKey)) {
      try {
        await _request({
          '@type': 'loadChats',
          'chat_list': {'@type': 'chatListFolder', 'chat_folder_id': folderId},
          'limit': limit,
        });
      } on TdLibRequestException catch (error) {
        if (error.code != 404) rethrow;
        _exhaustedChatLists.add(listKey);
      }
    }
    final queryLimit = (_chatListQueryLimits[listKey] ?? 0) + limit;
    _chatListQueryLimits[listKey] = queryLimit;
    final response = await _request({
      '@type': 'getChats',
      'chat_list': {'@type': 'chatListFolder', 'chat_folder_id': folderId},
      'limit': queryLimit,
    });
    final rawIds = response['chat_ids'];
    if (rawIds is! List<Object?>) {
      throw const TdJsonProtocolException('chat_ids_not_list');
    }
    final results = <TelegramChatSummary>[];
    for (final rawId in rawIds) {
      final chatId = _asInt(rawId);
      if (chatId == null) continue;
      final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
      final summary = _mapChatSummary(chat);
      if (summary == null) continue;
      _chatSummaries[chatId] = summary;
      results.add(summary);
      _updates.add(TelegramChatSummaryUpdate(summary));
      _scheduleMemberCountLookup(chatId, chat['type']);
      if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
        _downloadFileInBackground(summary.avatarFileId!);
      }
    }
    return List<TelegramChatSummary>.unmodifiable(results);
  }

  @override
  Future<void> createFolder(String name) async {
    final normalized = name.trim();
    if (normalized.isEmpty ||
        normalized.contains('\n') ||
        normalized.runes.length > 12) {
      throw ArgumentError.value(name, 'name', 'must be 1-12 characters');
    }
    final response = await _request({
      '@type': 'createChatFolder',
      'folder': {
        '@type': 'chatFolder',
        'name': {
          '@type': 'chatFolderName',
          'text': {
            '@type': 'formattedText',
            'text': normalized,
            'entities': [],
          },
          'animate_custom_emoji': false,
        },
        'icon': {'@type': 'chatFolderIcon', 'name': 'Custom'},
        'color_id': -1,
        'is_shareable': false,
        'pinned_chat_ids': <int>[],
        'included_chat_ids': <int>[],
        'excluded_chat_ids': <int>[],
        'exclude_muted': false,
        'exclude_read': false,
        'exclude_archived': false,
        'include_contacts': false,
        'include_non_contacts': false,
        'include_bots': false,
        'include_groups': false,
        'include_channels': false,
      },
    });
    final folder = _mapChatFolder(response);
    if (folder == null) {
      throw const TdJsonProtocolException('chat_folder_info_invalid');
    }
    _chatFolders[folder.id] = folder;
    _emitChatFolders();
  }

  @override
  Future<void> deleteFolder(int folderId) async {
    await _request({
      '@type': 'deleteChatFolder',
      'chat_folder_id': folderId,
      'leave_chat_ids': <int>[],
    });
    _chatFolders.remove(folderId);
    _chatListQueryLimits.remove('chatListFolder:$folderId');
    _exhaustedChatLists.remove('chatListFolder:$folderId');
    _emitChatFolders();
  }

  @override
  Future<void> addChatToFolder({
    required ChatId chatId,
    required int folderId,
  }) async {
    await _request({
      '@type': 'addChatToList',
      'chat_id': chatId.value,
      'chat_list': {'@type': 'chatListFolder', 'chat_folder_id': folderId},
    });
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> removeChatFromFolder({
    required ChatId chatId,
    required int folderId,
  }) async {
    await _request({
      '@type': 'removeChatFromList',
      'chat_id': chatId.value,
      'chat_list': {'@type': 'chatListFolder', 'chat_folder_id': folderId},
    });
    _chatListQueryLimits.remove('chatListFolder:$folderId');
    _exhaustedChatLists.remove('chatListFolder:$folderId');
    await _refreshChatSummary(chatId.value);
  }

  TelegramChatFolder? _mapChatFolder(Map<String, dynamic> value) {
    final id = _asInt(value['id']);
    final nameValue = value['name'];
    final formatted = nameValue is Map<String, dynamic>
        ? nameValue['text']
        : null;
    final name = formatted is Map<String, dynamic>
        ? _asString(formatted['text'])
        : '';
    final iconValue = value['icon'];
    final iconName = iconValue is Map<String, dynamic>
        ? _asString(iconValue['name'])
        : 'Custom';
    if (id == null || id <= 0 || name.isEmpty) return null;
    return TelegramChatFolder(id: id, name: name, iconName: iconName);
  }

  void _emitChatFolders() {
    final folders = _chatFolders.values.toList(growable: false)
      ..sort((left, right) => left.id.compareTo(right.id));
    _updates.add(TelegramChatFoldersUpdate(folders));
  }

  @override
  Future<List<TelegramChatSummary>> searchChats(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return const <TelegramChatSummary>[];
    final response = await _request({
      '@type': 'searchChats',
      'query': normalized,
      'limit': 100,
    });
    final rawIds = response['chat_ids'];
    if (rawIds is! List<Object?>) {
      throw const TdJsonProtocolException('chat_ids_not_list');
    }
    final results = <TelegramChatSummary>[];
    final seen = <int>{};
    for (final rawId in rawIds) {
      final chatId = _asInt(rawId);
      if (chatId == null) {
        throw const TdJsonProtocolException('chat_id_not_integer');
      }
      if (!seen.add(chatId)) continue;
      final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
      final summary = _mapChatSummary(chat);
      if (summary == null) continue;
      _chatSummaries[chatId] = summary;
      results.add(summary);
      _updates.add(TelegramChatSummaryUpdate(summary));
      _scheduleMemberCountLookup(chatId, chat['type']);
      if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
        _downloadFileInBackground(summary.avatarFileId!);
      }
    }
    return List<TelegramChatSummary>.unmodifiable(results);
  }

  @override
  Future<List<TelegramChatSummary>> searchPublicChats(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return const <TelegramChatSummary>[];
    final response = await _request({
      '@type': 'searchPublicChats',
      'query': normalized,
      'limit': 100,
    });
    final rawChats = response['chat_ids'];
    if (rawChats is! List<Object?>) {
      throw const TdJsonProtocolException('public_chat_ids_not_list');
    }
    final results = <TelegramChatSummary>[];
    final seen = <int>{};
    for (final rawId in rawChats) {
      final chatId = _asInt(rawId);
      if (chatId == null || !seen.add(chatId)) continue;
      final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
      final summary = _mapChatSummary(chat);
      if (summary == null) continue;
      _chatSummaries[chatId] = summary;
      results.add(summary);
      _updates.add(TelegramChatSummaryUpdate(summary));
      _scheduleMemberCountLookup(chatId, chat['type']);
      if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
        _downloadFileInBackground(summary.avatarFileId!);
      }
    }
    return List<TelegramChatSummary>.unmodifiable(results);
  }

  @override
  Future<TelegramChatMediaPage> searchChatMediaPage(
    int chatId, {
    int limit = 50,
    int fromMessageId = 0,
    TelegramChatMediaFilter filter = TelegramChatMediaFilter.all,
  }) async {
    if (chatId == 0) throw ArgumentError.value(chatId, 'chatId');
    if (fromMessageId < 0) {
      throw ArgumentError.value(fromMessageId, 'fromMessageId');
    }
    if (limit <= 0 || limit > 100) {
      throw ArgumentError.value(limit, 'limit');
    }
    final response = await _request({
      '@type': 'searchChatMessages',
      'chat_id': chatId,
      'query': '',
      'sender_id': null,
      'from_message_id': fromMessageId,
      'offset': 0,
      'limit': limit,
      'filter': switch (filter) {
        TelegramChatMediaFilter.all => null,
        TelegramChatMediaFilter.photoAndVideo => {
          '@type': 'searchMessagesFilterPhotoAndVideo',
        },
        TelegramChatMediaFilter.files => {
          '@type': 'searchMessagesFilterDocument',
        },
        TelegramChatMediaFilter.links => {'@type': 'searchMessagesFilterUrl'},
      },
    });
    final rawMessages = response['messages'];
    if (rawMessages is! List<Object?>) {
      throw const TdJsonProtocolException('chat_media_messages_not_list');
    }
    final results = <TelegramMessageUpdate>[];
    for (final rawMessage in rawMessages) {
      if (rawMessage is! Map<String, dynamic>) continue;
      final message = _mapMessage(
        rawMessage,
        delivery: TelegramUpdateDelivery.synchronized,
      );
      if (message?.media != null) results.add(message!);
    }
    final oldestMessageId = rawMessages
        .whereType<Map<String, dynamic>>()
        .map((message) => _asInt(message['id']))
        .whereType<int>()
        .fold<int?>(null, (oldest, id) {
          if (oldest == null || id < oldest) return id;
          return oldest;
        });
    final nextFromMessageId =
        rawMessages.length >= limit &&
            oldestMessageId != null &&
            oldestMessageId > 0
        ? oldestMessageId
        : null;
    return TelegramChatMediaPage(
      messages: List<TelegramMessageUpdate>.unmodifiable(results),
      nextFromMessageId: nextFromMessageId,
    );
  }

  @override
  Future<List<TelegramChatSummary>> searchContacts(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return const [];
    final response = await _request({
      '@type': 'searchContacts',
      'query': normalized,
      'limit': 30,
    });
    final users = response['user_ids'];
    if (users is! List<Object?>) {
      throw const TdJsonProtocolException('user_ids_not_list');
    }
    final results = <TelegramChatSummary>[];
    for (final rawUserId in users) {
      final userId = _asInt(rawUserId);
      if (userId == null) continue;
      final chat = await _request({
        '@type': 'createPrivateChat',
        'user_id': userId,
        'force': false,
      });
      final summary = _mapChatSummary(chat);
      if (summary == null) continue;
      _chatSummaries[summary.chatId.value] = summary;
      results.add(summary);
      _updates.add(TelegramChatSummaryUpdate(summary));
      if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
        _downloadFileInBackground(summary.avatarFileId!);
      }
    }
    return List<TelegramChatSummary>.unmodifiable(results);
  }

  @override
  Future<List<TelegramSearchedMessage>> searchMessages(
    String query, {
    TelegramMessageSearchFilter filter = TelegramMessageSearchFilter.all,
    TelegramMessageSearchChatType chatType = TelegramMessageSearchChatType.all,
    DateTime? fromDate,
    DateTime? toDate,
    int? senderUserId,
  }) async {
    final page = await searchMessagesPage(
      query,
      filter: filter,
      chatType: chatType,
      fromDate: fromDate,
      toDate: toDate,
      senderUserId: senderUserId,
    );
    return page.results;
  }

  @override
  Future<TelegramSearchedMessagePage> searchMessagesPage(
    String query, {
    String mainOffset = '',
    String archiveOffset = '',
    TelegramMessageSearchFilter filter = TelegramMessageSearchFilter.all,
    TelegramMessageSearchChatType chatType = TelegramMessageSearchChatType.all,
    DateTime? fromDate,
    DateTime? toDate,
    int? senderUserId,
  }) async {
    final normalized = query.trim();
    if (normalized.isEmpty) {
      return const TelegramSearchedMessagePage(
        results: [],
        mainOffset: '',
        archiveOffset: '',
      );
    }
    final results = <TelegramSearchedMessage>[];
    final seen = <(int, int)>{};
    final offsets = [mainOffset, archiveOffset];
    final initialPage = mainOffset.isEmpty && archiveOffset.isEmpty;
    final chatLists = const [
      {'@type': 'chatListMain'},
      {'@type': 'chatListArchive'},
    ];
    for (var index = 0; index < chatLists.length; index++) {
      final chatList = chatLists[index];
      if (!initialPage && offsets[index].isEmpty) {
        continue;
      }
      final response = await _request({
        '@type': 'searchMessages',
        'chat_list': chatList,
        'query': normalized,
        'offset': offsets[index],
        'limit': 30,
        'filter': _searchMessageFilter(filter),
        'chat_type_filter': _searchChatTypeFilter(chatType),
        'min_date': _searchDateSeconds(fromDate),
        'max_date': _searchDateSeconds(toDate, endOfDay: true),
        'sender_id': senderUserId == null
            ? null
            : {'@type': 'messageSenderUser', 'user_id': senderUserId},
      });
      final messages = response['messages'];
      if (messages is! List<Object?>) {
        throw const TdJsonProtocolException('messages_not_list');
      }
      final nextOffset = _asString(response['next_offset']);
      offsets[index] = nextOffset;
      for (final rawMessage in messages) {
        if (rawMessage is! Map<String, dynamic>) continue;
        final message = _mapMessage(
          rawMessage,
          delivery: TelegramUpdateDelivery.synchronized,
        );
        if (message == null ||
            !seen.add((message.chatId.value, message.messageId))) {
          continue;
        }
        final chatId = message.chatId.value;
        var summary = _chatSummaries[chatId];
        if (summary == null) {
          final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
          summary = _mapChatSummary(chat);
          if (summary == null) continue;
          _chatSummaries[chatId] = summary;
        }
        results.add(TelegramSearchedMessage(chat: summary, message: message));
      }
    }
    return TelegramSearchedMessagePage(
      results: List.unmodifiable(results),
      mainOffset: offsets[0],
      archiveOffset: offsets[1],
    );
  }

  Map<String, dynamic>? _searchMessageFilter(
    TelegramMessageSearchFilter filter,
  ) => switch (filter) {
    TelegramMessageSearchFilter.all => null,
    TelegramMessageSearchFilter.photo => const {
      '@type': 'searchMessagesFilterPhoto',
    },
    TelegramMessageSearchFilter.video => const {
      '@type': 'searchMessagesFilterVideo',
    },
    TelegramMessageSearchFilter.photoAndVideo => const {
      '@type': 'searchMessagesFilterPhotoAndVideo',
    },
    TelegramMessageSearchFilter.audio => const {
      '@type': 'searchMessagesFilterAudio',
    },
    TelegramMessageSearchFilter.voiceNote => const {
      '@type': 'searchMessagesFilterVoiceNote',
    },
    TelegramMessageSearchFilter.document => const {
      '@type': 'searchMessagesFilterDocument',
    },
    TelegramMessageSearchFilter.url => const {
      '@type': 'searchMessagesFilterUrl',
    },
  };

  int _searchDateSeconds(DateTime? date, {bool endOfDay = false}) {
    if (date == null) return 0;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      endOfDay ? 23 : 0,
      endOfDay ? 59 : 0,
      endOfDay ? 59 : 0,
      endOfDay ? 999 : 0,
    ).toUtc();
    return value.millisecondsSinceEpoch ~/ 1000;
  }

  Map<String, dynamic>? _searchChatTypeFilter(
    TelegramMessageSearchChatType chatType,
  ) => switch (chatType) {
    TelegramMessageSearchChatType.all => null,
    TelegramMessageSearchChatType.privateChat => const {
      '@type': 'searchMessagesChatTypeFilterPrivate',
    },
    TelegramMessageSearchChatType.basicGroup => const {
      '@type': 'searchMessagesChatTypeFilterGroup',
    },
    TelegramMessageSearchChatType.supergroup => const {
      '@type': 'searchMessagesChatTypeFilterGroup',
    },
    TelegramMessageSearchChatType.channel => const {
      '@type': 'searchMessagesChatTypeFilterChannel',
    },
  };

  Future<TelegramChatSummary?> _ensureSavedMessagesChat() async {
    for (final summary in _chatSummaries.values) {
      if (summary.isSavedMessages) return summary;
    }

    final ownUserId = _ownUserId;
    if (ownUserId == null) return null;
    final chat = await _request({
      '@type': 'createPrivateChat',
      'user_id': ownUserId,
      'force': false,
    });
    final summary = _mapChatSummary(chat);
    if (summary == null || !summary.isSavedMessages) return null;
    _chatSummaries[summary.chatId.value] = summary;
    if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
      _downloadFileInBackground(summary.avatarFileId!);
    }
    return summary;
  }

  @override
  Future<void> setArchived({
    required ChatId chatId,
    required bool archived,
  }) async {
    await _request({
      '@type': 'addChatToList',
      'chat_id': chatId.value,
      'chat_list': {'@type': archived ? 'chatListArchive' : 'chatListMain'},
    });
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> setPinned({required ChatId chatId, required bool pinned}) async {
    final summary = _chatSummaries[chatId.value];
    await _request({
      '@type': 'toggleChatIsPinned',
      'chat_id': chatId.value,
      'chat_list': {
        '@type': summary?.isArchived == true
            ? 'chatListArchive'
            : 'chatListMain',
      },
      'is_pinned': pinned,
    });
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> setMarkedUnread({
    required ChatId chatId,
    required bool unread,
  }) async {
    await _request({
      '@type': 'toggleChatIsMarkedAsUnread',
      'chat_id': chatId.value,
      'is_marked_as_unread': unread,
    });
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> setMuted({required ChatId chatId, required bool muted}) async {
    final chat = await _request({'@type': 'getChat', 'chat_id': chatId.value});
    final existing = chat['notification_settings'];
    final settings = existing is Map<String, dynamic>
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{};
    settings
      ..['@type'] = 'chatNotificationSettings'
      ..['use_default_mute_for'] = !muted
      ..['mute_for'] = muted ? 367 * 24 * 60 * 60 : 0;
    await _request({
      '@type': 'setChatNotificationSettings',
      'chat_id': chatId.value,
      'notification_settings': settings,
    });
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> clearHistory({required ChatId chatId}) async {
    await _request({
      '@type': 'deleteChatHistory',
      'chat_id': chatId.value,
      'remove_from_chat_list': false,
      'revoke': false,
    });
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> leaveChat({required ChatId chatId}) async {
    await _request({'@type': 'leaveChat', 'chat_id': chatId.value});
  }

  @override
  Future<void> joinChat({required ChatId chatId}) async {
    await _request({'@type': 'joinChat', 'chat_id': chatId.value});
    await _refreshChatSummary(chatId.value);
  }

  @override
  Future<void> joinChatByInviteLink({required String inviteLink}) async {
    final normalized = inviteLink.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(inviteLink, 'inviteLink');
    }
    final response = await _request({
      '@type': 'joinChatByInviteLink',
      'invite_link': normalized,
    });
    final chatId = _asInt(response['id']);
    if (chatId != null) await _refreshChatSummary(chatId);
  }

  TelegramChatSummary? _mapChatSummary(
    Map<String, dynamic> chat, {
    bool fallbackArchived = false,
  }) {
    final chatId = _asInt(chat['id']);
    final type = chat['type'];
    if (chatId == null || type is! Map<String, dynamic>) return null;
    final kind = _mapChatKind(type);
    if (kind == null) return null;
    final isSavedMessages =
        kind == TelegramChatKind.privateChat &&
        _ownUserId != null &&
        _asInt(type['user_id']) == _ownUserId;
    final positions = chat['positions'];
    var archived = fallbackArchived;
    var inList = positions is! List<Object?>;
    var pinned = false;
    var order = 0;
    if (positions is List<Object?>) {
      for (final raw in positions) {
        if (raw is! Map<String, dynamic>) continue;
        final list = raw['list'];
        final listType = list is Map<String, dynamic> ? list['@type'] : null;
        if (listType != 'chatListMain' && listType != 'chatListArchive') {
          continue;
        }
        final candidate = _asInt(raw['order']) ?? 0;
        pinned = raw['is_pinned'] == true;
        if (candidate > 0) {
          inList = true;
          archived = listType == 'chatListArchive';
          order = candidate;
          break;
        }
      }
    }
    final lastMessage = chat['last_message'];
    final notificationSettings = chat['notification_settings'];
    final lastActivitySeconds = lastMessage is Map<String, dynamic>
        ? _asInt(lastMessage['date']) ?? 0
        : 0;
    final lastContent = lastMessage is Map<String, dynamic>
        ? lastMessage['content']
        : null;
    final mappedLastContent = lastContent is Map<String, dynamic>
        ? _mapMessageContent(lastContent)
        : null;
    final photo = chat['photo'];
    final small = photo is Map<String, dynamic> ? photo['small'] : null;
    final avatar = small is Map<String, dynamic> ? small : null;
    final avatarLocal = avatar?['local'];
    final avatarPath =
        avatarLocal is Map<String, dynamic> &&
            avatarLocal['is_downloading_completed'] == true
        ? _nonEmptyString(avatarLocal['path'])
        : null;
    final chatTheme = _mapChatTheme(chat['theme']);
    final chatBackground = _mapThemeBackground(chat['background']);
    return TelegramChatSummary(
      chatId: ChatId(chatId),
      title: _asString(chat['title']),
      lastActivityUnixMilliseconds: lastActivitySeconds * 1000,
      kind: kind,
      isArchived: isSavedMessages ? false : archived,
      isPinned: pinned,
      isMarkedUnread: chat['is_marked_as_unread'] == true,
      isMuted:
          notificationSettings is Map<String, dynamic> &&
          (_asInt(notificationSettings['mute_for']) ?? 0) > 0,
      avatarFileId: _asInt(avatar?['id']),
      avatarLocalPath: avatarPath,
      listOrder: order,
      unreadCount: _asInt(chat['unread_count']) ?? 0,
      isInChatList: isSavedMessages || inList,
      lastMessageId: lastMessage is Map<String, dynamic>
          ? _asInt(lastMessage['id'])
          : null,
      lastMessageText: mappedLastContent?.text,
      lastMessageMediaKind: mappedLastContent?.media?.kind,
      lastMessageUnsupported:
          lastContent is Map<String, dynamic> && mappedLastContent == null,
      draftText: _mapDraftText(chat['draft_message']),
      isSavedMessages: isSavedMessages,
      peerUserId: kind == TelegramChatKind.privateChat
          ? _asInt(type['user_id'])
          : null,
      memberCount: _asInt(chat['member_count']),
      chatTheme: chatTheme,
      background: chatBackground,
    );
  }

  static TelegramChatTheme? _mapChatTheme(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final name = _asString(raw['name']);
    final light = _mapThemeSettings(raw['light_settings']);
    final dark = _mapThemeSettings(raw['dark_settings']);
    if (name.isEmpty && light == null && dark == null) return null;
    return TelegramChatTheme(name: name, light: light, dark: dark);
  }

  static TelegramThemeSettings? _mapThemeSettings(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    return TelegramThemeSettings(
      accentColor: _asInt(raw['accent_color']),
      outgoingMessageAccentColor: _asInt(raw['outgoing_message_accent_color']),
      background: _mapThemeBackground(raw['background']),
    );
  }

  static TelegramThemeBackground? _mapThemeBackground(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final nested = raw['background'];
    final source = nested is Map<String, dynamic> ? nested : raw;
    final backgroundType = source['type'];
    final typeMap = backgroundType is Map<String, dynamic>
        ? backgroundType
        : const <String, dynamic>{};
    final fill = source['fill'] ?? typeMap['fill'];
    final fillMap = fill is Map<String, dynamic> ? fill : source;
    final type = _asString(fillMap['@type']);
    final colors = <int>[];
    final document = source['document'];
    final documentMap = document is Map<String, dynamic> ? document : null;
    final local = documentMap?['local'];
    final localMap = local is Map<String, dynamic> ? local : null;
    final localPath = localMap?['is_downloading_completed'] == true
        ? _nonEmptyString(localMap?['path'])
        : null;
    switch (type) {
      case 'backgroundFillSolid':
        final color = _asInt(fillMap['color']);
        if (color != null) colors.add(color);
      case 'backgroundFillGradient':
        final top = _asInt(fillMap['top_color']);
        final bottom = _asInt(fillMap['bottom_color']);
        if (top != null) colors.add(top);
        if (bottom != null) colors.add(bottom);
      case 'backgroundFillFreeformGradient':
        final values = fillMap['colors'];
        if (values is List<Object?>) {
          colors.addAll(values.map(_asInt).whereType<int>());
        }
    }
    if (colors.isEmpty) {
      final color = _asInt(source['color']);
      if (color != null) colors.add(color);
    }
    if (colors.isEmpty && documentMap == null) return null;
    return TelegramThemeBackground(
      kind: switch (type) {
        'backgroundFillSolid' => 'solid',
        'backgroundFillFreeformGradient' => 'freeform',
        'backgroundFillGradient' => 'gradient',
        _ => 'solid',
      },
      colors: List.unmodifiable(colors),
      rotation: _asInt(fillMap['rotation_angle']) ?? 0,
      isInverted: fillMap['is_inverted'] == true,
      fileId: _asInt(documentMap?['id']),
      localPath: localPath,
    );
  }

  Future<void> _refreshChatSummary(int chatId) async {
    try {
      final chat = await _request({'@type': 'getChat', 'chat_id': chatId});
      final summary = _mapChatSummary(chat);
      if (summary == null) return;
      _chatSummaries[chatId] = summary;
      _updates.add(TelegramChatSummaryUpdate(summary));
      _scheduleMemberCountLookup(chatId, chat['type']);
      if (summary.avatarFileId != null && summary.avatarLocalPath == null) {
        _downloadFileInBackground(summary.avatarFileId!);
      }
      final background = summary.background;
      if (background?.fileId != null && background?.localPath == null) {
        _downloadFileInBackground(background!.fileId!);
      }
    } on Object {
      // A later TDLib update or hydration can retry transient metadata failures.
    }
  }

  void _scheduleMemberCountLookup(int chatId, Object? typeValue) {
    if (typeValue is! Map<String, dynamic> ||
        _chatSummaries[chatId]?.memberCount != null ||
        !_memberCountLookups.add(chatId)) {
      return;
    }
    unawaited(_loadMemberCount(chatId, typeValue));
  }

  Future<void> _loadMemberCount(
    int chatId,
    Map<String, dynamic> chatType,
  ) async {
    final Map<String, dynamic>? request = switch (chatType['@type']) {
      'chatTypeBasicGroup' => {
        '@type': 'getBasicGroup',
        'basic_group_id': _asInt(chatType['basic_group_id']),
      },
      'chatTypeSupergroup' => {
        '@type': 'getSupergroup',
        'supergroup_id': _asInt(chatType['supergroup_id']),
      },
      _ => null,
    };
    if (request == null || request.values.any((value) => value == null)) return;
    try {
      final result = await _request(request);
      final count = _asInt(result['member_count']);
      final current = _chatSummaries[chatId];
      if (count == null || current == null) return;
      final summary = current.copyWith(memberCount: count);
      _chatSummaries[chatId] = summary;
      _updates.add(TelegramChatSummaryUpdate(summary));
    } on Object {
      // If membership is unavailable, no unverified status text is shown.
    }
  }

  @override
  Future<List<TelegramMessageUpdate>> loadHistory({
    required ChatId chatId,
    required int limit,
    int fromMessageId = 0,
  }) async {
    if (limit <= 0 || limit > 100 || fromMessageId < 0) {
      throw ArgumentError('history limit or pagination cursor is invalid');
    }
    final response = await _request({
      '@type': 'getChatHistory',
      'chat_id': chatId.value,
      'from_message_id': fromMessageId,
      'offset': 0,
      'limit': limit,
      'only_local': false,
    });
    final values = response['messages'];
    if (values is! List<Object?>) {
      throw const TdJsonProtocolException('history_messages_not_list');
    }
    final lookups = <Future<void>>{};
    for (final value in values) {
      if (value is! Map<String, dynamic>) continue;
      final sender = _mapSender(value['sender_id']);
      if (sender == null) continue;
      final lookup = _senderLookups[(sender.kind, sender.id)];
      if (lookup != null) lookups.add(lookup);
    }
    if (lookups.isNotEmpty) {
      await Future.any<void>([
        Future.wait(lookups).then((_) {}),
        Future<void>.delayed(const Duration(seconds: 3)),
      ]);
    }
    final result = <TelegramMessageUpdate>[];
    for (final value in values.reversed) {
      if (value == null) continue;
      if (value is! Map<String, dynamic>) {
        throw const TdJsonProtocolException('history_message_invalid');
      }
      final mapped = _mapMessage(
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
  Future<TelegramMessageUpdate?> loadPinnedMessage({
    required ChatId chatId,
  }) async {
    final response = await _request({
      '@type': 'getChatPinnedMessage',
      'chat_id': chatId.value,
    });
    final value = response['message'];
    if (value is! Map<String, dynamic>) return null;
    final mapped = _mapMessage(
      value,
      delivery: TelegramUpdateDelivery.synchronized,
    );
    if (mapped == null || mapped.chatId != chatId) return null;
    return mapped.copyWith(isPinned: true);
  }

  @override
  Future<void> viewMessages({
    required ChatId chatId,
    required List<int> messageIds,
  }) async {
    final validIds = messageIds.where((id) => id > 0).toSet().toList();
    if (validIds.isEmpty) return;
    await _request({
      '@type': 'viewMessages',
      'chat_id': chatId.value,
      'message_ids': validIds,
      'source': null,
      'force_read': true,
    });
  }

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) => _sendText(
    chatId: chatId,
    text: text,
    idempotencyKey: idempotencyKey,
    replyToMessageId: null,
    messageThreadId: messageThreadId,
  );

  @override
  Future<TelegramSendReceipt> sendScheduledText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    required DateTime scheduleAt,
    int? messageThreadId,
  }) {
    final now = DateTime.now().toUtc();
    final scheduled = scheduleAt.toUtc();
    if (!scheduled.isAfter(now)) {
      throw ArgumentError.value(
        scheduleAt,
        'scheduleAt',
        'must be in the future',
      );
    }
    if (scheduled.isAfter(now.add(const Duration(days: 367)))) {
      throw ArgumentError.value(
        scheduleAt,
        'scheduleAt',
        'must be within 367 days',
      );
    }
    return _sendText(
      chatId: chatId,
      text: text,
      idempotencyKey: idempotencyKey,
      replyToMessageId: null,
      messageThreadId: messageThreadId,
      schedulingState: {
        '@type': 'messageSchedulingStateSendAtDate',
        'send_date': scheduled.millisecondsSinceEpoch ~/ 1000,
        'repeat_period': 0,
      },
    );
  }

  @override
  Future<TelegramSendReceipt> sendWhenOnlineText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) => _sendText(
    chatId: chatId,
    text: text,
    idempotencyKey: idempotencyKey,
    replyToMessageId: null,
    messageThreadId: messageThreadId,
    schedulingState: const {'@type': 'messageSchedulingStateSendWhenOnline'},
  );

  @override
  Future<TelegramSendReceipt> sendSilentlyText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) => _sendText(
    chatId: chatId,
    text: text,
    idempotencyKey: idempotencyKey,
    replyToMessageId: null,
    messageThreadId: messageThreadId,
    disableNotification: true,
  );

  @override
  Future<List<TelegramScheduledMessage>> loadScheduledMessages({
    required ChatId chatId,
  }) async {
    final response = await _request({
      '@type': 'getChatScheduledMessages',
      'chat_id': chatId.value,
    });
    final rawMessages = response['messages'];
    if (rawMessages is! List<Object?>) {
      throw const TdJsonProtocolException('scheduled_messages_not_list');
    }
    final result = <TelegramScheduledMessage>[];
    for (final raw in rawMessages) {
      if (raw is! Map<String, dynamic>) continue;
      final mapped = _mapMessage(
        raw,
        delivery: TelegramUpdateDelivery.synchronized,
      );
      if (mapped == null) continue;
      final state = raw['scheduling_state'];
      final stateMap = state is Map<String, dynamic> ? state : null;
      final type = stateMap?['@type'];
      final sendDate = _asInt(stateMap?['send_date']);
      result.add(
        TelegramScheduledMessage(
          message: mapped,
          scheduledAt: sendDate == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(sendDate * 1000),
          sendWhenOnline: type == 'messageSchedulingStateSendWhenOnline',
        ),
      );
    }
    return List<TelegramScheduledMessage>.unmodifiable(result);
  }

  @override
  Future<void> cancelScheduledMessage({
    required ChatId chatId,
    required int messageId,
  }) async {
    if (messageId <= 0) throw ArgumentError.value(messageId, 'messageId');
    await _request({
      '@type': 'deleteMessages',
      'chat_id': chatId.value,
      'message_ids': [messageId],
      'revoke': true,
    });
  }

  @override
  Future<TelegramSendReceipt> sendContact({
    required ChatId chatId,
    required TelegramContactDraft contact,
    required String idempotencyKey,
    int? messageThreadId,
  }) => _sendText(
    chatId: chatId,
    text: '',
    idempotencyKey: idempotencyKey,
    replyToMessageId: null,
    messageThreadId: messageThreadId,
    inputMessageContent: {
      '@type': 'inputMessageContact',
      'contact': {
        '@type': 'inputContact',
        'phone_number': contact.phoneNumber,
        'first_name': contact.firstName,
        'last_name': contact.lastName,
        'vcard': '',
        'user_id': contact.userId ?? 0,
      },
    },
  );

  @override
  Future<TelegramSendReceipt> sendLocation({
    required ChatId chatId,
    required TelegramLocationDraft location,
    required String idempotencyKey,
    int? messageThreadId,
  }) {
    if (location.livePeriod < 0 ||
        location.livePeriod > 86400 ||
        (location.livePeriod != 0 &&
            !const <int>[60, 900, 3600, 86400].contains(location.livePeriod))) {
      throw ArgumentError.value(location.livePeriod, 'livePeriod');
    }
    final horizontalAccuracy = location.horizontalAccuracy;
    if (horizontalAccuracy != null &&
        (!horizontalAccuracy.isFinite ||
            horizontalAccuracy < 0 ||
            horizontalAccuracy > 1500)) {
      throw ArgumentError.value(
        horizontalAccuracy,
        'horizontalAccuracy',
        'must be between 0 and 1500 meters',
      );
    }
    return _sendText(
      chatId: chatId,
      text: '',
      idempotencyKey: idempotencyKey,
      replyToMessageId: null,
      messageThreadId: messageThreadId,
      inputMessageContent: {
        '@type': 'inputMessageLocation',
        'location': {
          '@type': 'location',
          'latitude': location.latitude,
          'longitude': location.longitude,
          'horizontal_accuracy': horizontalAccuracy ?? 0,
          'live_period': location.livePeriod,
          'heading': 0,
          'proximity_alert_radius': 0,
        },
      },
    );
  }

  @override
  Future<void> sendChatActivity({
    required ChatId chatId,
    required TelegramChatActivityKind? activity,
  }) async {
    await _request({
      '@type': 'sendChatAction',
      'chat_id': chatId.value,
      'message_thread_id': 0,
      'action': activity == null
          ? const {'@type': 'chatActionCancel'}
          : {'@type': _chatActionType(activity)},
    });
  }

  String _chatActionType(TelegramChatActivityKind activity) =>
      switch (activity) {
        TelegramChatActivityKind.typing => 'chatActionTyping',
        TelegramChatActivityKind.recordingVoiceNote =>
          'chatActionRecordingVoiceNote',
        TelegramChatActivityKind.uploadingPhoto => 'chatActionUploadingPhoto',
        TelegramChatActivityKind.uploadingVideo => 'chatActionUploadingVideo',
        TelegramChatActivityKind.uploadingDocument =>
          'chatActionUploadingDocument',
        TelegramChatActivityKind.choosingSticker => 'chatActionChoosingSticker',
      };

  @override
  Future<void> downloadFile(int fileId) async {
    if (fileId <= 0) throw ArgumentError.value(fileId, 'fileId');
    final file = await _request({
      '@type': 'downloadFile',
      'file_id': fileId,
      'priority': 16,
      'offset': 0,
      'limit': 0,
      'synchronous': false,
    });
    _emitLocalFileUpdate(file);
  }

  void _downloadFileInBackground(int fileId) {
    unawaited(downloadFile(fileId).catchError((Object _) {}));
  }

  @override
  Future<void> cancelDownloadFile(int fileId) async {
    await _request({
      '@type': 'cancelDownloadFile',
      'file_id': fileId,
      'only_if_pending': false,
    });
  }

  @override
  Future<TelegramSendReceipt> sendMedia({
    required ChatId chatId,
    required TelegramOutgoingMedia media,
    required String idempotencyKey,
    int? messageThreadId,
  }) => _sendText(
    chatId: chatId,
    text: media.caption,
    idempotencyKey: idempotencyKey,
    replyToMessageId: null,
    messageThreadId: messageThreadId,
    inputMessageContent: _inputMessageMedia(media),
  );

  @override
  Future<List<int>> sendMediaAlbum({
    required ChatId chatId,
    required List<TelegramOutgoingMedia> media,
    int? messageThreadId,
  }) async {
    if (media.length < 2 ||
        media.length > 10 ||
        media.any(
          (item) =>
              item.kind != TelegramMediaKind.photo &&
              item.kind != TelegramMediaKind.video,
        )) {
      throw ArgumentError.value(
        media.length,
        'media',
        'album must contain 2-10 photos or videos',
      );
    }
    final response = await _request({
      '@type': 'sendMessageAlbum',
      'chat_id': chatId.value,
      'topic_id': messageThreadId,
      'reply_to': null,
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
        'sending_id': _allocateSendingId(),
        'only_preview': false,
      },
      'input_message_contents': media.map(_inputMessageMedia).toList(),
    }).timeout(sendConfirmationTimeout);
    final messages = response['messages'];
    if (messages is! List<Object?>) {
      throw const TdJsonProtocolException('album_messages_not_list');
    }
    final ids = <int>[];
    for (final value in messages) {
      if (value is Map<String, dynamic>) {
        final id = _asInt(value['id']);
        if (id != null) ids.add(id);
      }
    }
    if (ids.length != media.length) {
      throw const TdJsonProtocolException('album_message_count_mismatch');
    }
    return List<int>.unmodifiable(ids);
  }

  Future<TelegramSendReceipt> _sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    required int? replyToMessageId,
    int? messageThreadId,
    Map<String, dynamic>? inputMessageContent,
    Map<String, dynamic>? schedulingState,
    bool disableNotification = false,
  }) async {
    if (text.isEmpty && inputMessageContent == null) {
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
        'topic_id': messageThreadId,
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
          'disable_notification': disableNotification,
          'from_background': false,
          'protect_content': false,
          'allow_paid_broadcast': false,
          'paid_message_star_count': 0,
          'update_order_of_installed_sticker_sets': false,
          'scheduling_state': schedulingState,
          'effect_id': 0,
          'sending_id': sendingId,
          'only_preview': false,
        },
        'reply_markup': null,
        'input_message_content': inputMessageContent ?? _inputMessageText(text),
      }).timeout(sendConfirmationTimeout);
    } on TdLibRequestException catch (error) {
      _completeSendFailed(attempt, notifyWaiter: false);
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
    int? messageThreadId,
  }) {
    _requireMessageId(replyToMessageId);
    return _sendText(
      chatId: chatId,
      text: text,
      idempotencyKey: idempotencyKey,
      replyToMessageId: replyToMessageId,
      messageThreadId: messageThreadId,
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
  Future<void> editCaption({
    required ChatId chatId,
    required int messageId,
    required String caption,
  }) async {
    _requirePositiveId(messageId, 'messageId');
    await _request({
      '@type': 'editMessageCaption',
      'chat_id': chatId.value,
      'message_id': messageId,
      'caption': {
        '@type': 'formattedText',
        'text': caption,
        'entities': const <Object?>[],
      },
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
  Future<void> deleteMessages({
    required ChatId chatId,
    required List<int> messageIds,
    required bool revoke,
  }) async {
    final validIds = messageIds.where((id) => id > 0).toSet().toList();
    if (validIds.isEmpty) throw ArgumentError.value(messageIds, 'messageIds');
    await _request({
      '@type': 'deleteMessages',
      'chat_id': chatId.value,
      'message_ids': validIds,
      'revoke': revoke,
    });
  }

  @override
  Future<void> forwardMessages({
    required ChatId fromChatId,
    required List<int> messageIds,
    required ChatId toChatId,
  }) async {
    final validIds = messageIds.where((id) => id > 0).toSet().toList();
    if (validIds.isEmpty) throw ArgumentError.value(messageIds, 'messageIds');
    final response = await _request({
      '@type': 'forwardMessages',
      'chat_id': toChatId.value,
      'topic_id': null,
      'from_chat_id': fromChatId.value,
      'message_ids': validIds,
      'options': null,
      'send_copy': false,
      'remove_caption': false,
    });
    final messages = response['messages'];
    if (messages is! List<Object?> || messages.length != validIds.length) {
      throw const TdJsonProtocolException('forwarded_messages_invalid');
    }
  }

  @override
  Future<void> setMessagePinned({
    required ChatId chatId,
    required int messageId,
    required bool pinned,
  }) async {
    _requireMessageId(messageId);
    await _request({
      '@type': pinned ? 'pinChatMessage' : 'unpinChatMessage',
      'chat_id': chatId.value,
      'message_id': messageId,
      if (pinned) 'disable_notification': false,
      if (pinned) 'only_for_self': false,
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
  Future<void> retryFailedMessage({
    required ChatId chatId,
    required int messageId,
  }) async {
    _requireMessageId(messageId);
    await _request({
      '@type': 'resendMessages',
      'chat_id': chatId.value,
      'message_ids': <int>[messageId],
      'quote': null,
      'paid_message_star_count': 0,
    });
  }

  @override
  Future<void> submitPhoneNumber(String phoneNumber) async {
    final request = {
      '@type': 'setAuthenticationPhoneNumber',
      'phone_number': phoneNumber,
      'settings': null,
    };
    if (_authorizationState is TelegramAuthorizationWaitOtherDevice) {
      final closed = _authorizationStates.stream
          .firstWhere((state) => state is TelegramAuthorizationClosed)
          .timeout(const Duration(seconds: 20));
      // Unigram keeps the same TDLib client alive: logout is only the
      // authorization-mode transition, not a full runtime restart.
      await _request({'@type': 'logOut'});
      await closed;
      await _request(request);
      return;
    }
    await _submitForState(
      expected: TelegramAuthorizationWaitPhoneNumber,
      request: request,
      value: phoneNumber,
    );
  }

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
  Future<void> cancelQrCodeAuthentication() async {
    _requireAuthorizationState(TelegramAuthorizationWaitOtherDevice);
    final closed = _authorizationStates.stream
        .firstWhere((state) => state is TelegramAuthorizationClosed)
        .timeout(const Duration(seconds: 20));
    await _request({'@type': 'logOut'});
    await closed;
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
      throw TdLibRequestException(
        code: _asInt(response['code']) ?? 0,
        requestType: _asString(request['@type']),
        message: _asString(response['message']),
      );
    }
    return response;
  }

  void _handleUpdate(Map<String, dynamic> update) {
    switch (update['@type']) {
      case 'updateChatFolders':
        final rawFolders = update['chat_folders'];
        if (rawFolders is List<Object?>) {
          _chatFolders.clear();
          for (final rawFolder in rawFolders) {
            if (rawFolder is! Map<String, dynamic>) continue;
            final folder = _mapChatFolder(rawFolder);
            if (folder != null) _chatFolders[folder.id] = folder;
          }
          _emitChatFolders();
        }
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
      case 'updateFile':
        final file = update['file'];
        if (file is Map<String, dynamic>) _emitLocalFileUpdate(file);
      case 'updateUser':
        final user = update['user'];
        if (user is Map<String, dynamic>) _recordUserName(user);
      case 'updateUserStatus':
        final userId = _asInt(update['user_id']);
        final status = update['status'];
        if (userId != null && status is Map<String, dynamic>) {
          _updates.add(
            TelegramUserPresenceUpdate(
              userId: userId,
              presence: _mapUserPresence(status),
            ),
          );
        }
      case 'updateActiveNotifications':
        _handleActiveNotifications(update);
      case 'updateNotificationGroup':
        _handleNotificationGroup(update);
      case 'updateNotification':
        final notification = update['notification'];
        if (notification is Map<String, dynamic>) {
          _emitNotification(notification);
        }
      case 'updateChatPosition':
      case 'updateChatLastMessage':
      case 'updateChatTitle':
      case 'updateChatPhoto':
      case 'updateChatUnreadMentionCount':
      case 'updateChatUnreadCount':
      case 'updateChatIsMarkedAsUnread':
        final chatId = _asInt(update['chat_id']);
        if (chatId != null) unawaited(_refreshChatSummary(chatId));
      case 'updateChatReadInbox':
        final chatId = _asInt(update['chat_id']);
        final readId = _asInt(update['last_read_inbox_message_id']);
        if (chatId != null && readId != null) {
          unawaited(_refreshChatSummary(chatId));
          _updates.add(
            TelegramIncomingReadUpdate(
              chatId: ChatId(chatId),
              lastReadInboxMessageId: readId,
              unreadCount: _asInt(update['unread_count']) ?? 0,
            ),
          );
        }
      case 'updateChatPermissions':
        final chatId = _asInt(update['chat_id']);
        if (chatId != null) {
          _updates.add(TelegramChatPermissionsChangedUpdate(ChatId(chatId)));
        }
      case 'updateChatTheme':
      case 'updateChatBackground':
        final chatId = _asInt(update['chat_id']);
        if (chatId != null) unawaited(_refreshChatSummary(chatId));
      case 'updateChatDraftMessage':
        final chatId = _asInt(update['chat_id']);
        if (chatId != null) {
          _updates.add(
            TelegramChatDraftUpdate(
              chatId: ChatId(chatId),
              text: _mapDraftText(update['draft_message']) ?? '',
            ),
          );
          unawaited(_refreshChatSummary(chatId));
        }
      case 'updateGreetingSticker':
        final rawSticker = update['sticker'];
        if (rawSticker is Map<String, dynamic>) {
          final sticker = _mapSticker(rawSticker);
          if (sticker.fileId > 0) {
            _greetingSticker = sticker;
            _downloadFileInBackground(sticker.fileId);
            _updates.add(TelegramGreetingStickerUpdate(sticker));
          }
        }
      case 'updateChatAction':
        final chatId = _asInt(update['chat_id']);
        final action = update['action'];
        if (chatId != null) {
          _updates.add(
            TelegramChatActivityUpdate(
              chatId: ChatId(chatId),
              activity: _mapChatActivity(action),
            ),
          );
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
      case 'updateMessageInteractionInfo':
        final chatId = _asInt(update['chat_id']);
        final messageId = _asInt(update['message_id']);
        if (chatId != null && messageId != null) {
          _updates.add(
            TelegramMessageReactionsUpdate(
              chatId: ChatId(chatId),
              messageId: messageId,
              reactions: _mapMessageReactions(update['interaction_info']),
            ),
          );
        }
      case 'updatePoll':
        final poll = update['poll'];
        if (poll is Map<String, dynamic>) {
          final mapped = _mapPoll(poll);
          if (mapped != null) _updates.add(TelegramPollUpdate(mapped));
        }
      case 'updateStory':
      case 'updateStoryPostSucceeded':
        final rawStory = update['story'];
        if (rawStory is Map<String, dynamic>) {
          final mapped = _mapStory(rawStory);
          if (mapped != null) _updates.add(TelegramStoryUpdate(mapped));
        }
      case 'updateStoryDeleted':
        final posterChatId = _asInt(update['story_poster_chat_id']);
        final storyId = _asInt(update['story_id']);
        if (posterChatId != null && storyId != null) {
          _updates.add(
            TelegramStoryDeletedUpdate(
              posterChatId: ChatId(posterChatId),
              storyId: storyId,
            ),
          );
        }
      case 'updateSecretChat':
        final rawSecretChat = update['secret_chat'];
        if (rawSecretChat is Map<String, dynamic>) {
          final mapped = _mapSecretChat(rawSecretChat);
          if (mapped != null) {
            _updates.add(TelegramSecretChatUpdate(mapped));
          }
        }
      case 'updateCall':
        final call = update['call'];
        if (call is Map<String, dynamic>) {
          final mapped = _mapCall(call);
          if (mapped != null) _updates.add(TelegramCallUpdate(mapped));
        }
      case 'updateNewCallSignalingData':
        final callId = _asInt(update['call_id']);
        final encoded = _nonEmptyString(update['data']);
        if (callId != null &&
            encoded != null &&
            TelegramCallsSignalingPolicy.acceptsEncodedLength(encoded.length)) {
          try {
            final data = base64Decode(encoded);
            if (TelegramCallsSignalingPolicy.acceptsDecodedLength(
              data.length,
            )) {
              _updates.add(
                TelegramCallSignalingUpdate(
                  callId: callId,
                  data: List<int>.unmodifiable(data),
                ),
              );
            }
          } on FormatException {
            // Ignore malformed signaling from an unsupported update.
          }
        }
      case 'updateNewCallbackQuery':
        final chatId = _asInt(update['chat_id']);
        final messageId = _asInt(update['message_id']);
        final id = _asInt(update['id']);
        final payload = update['payload'];
        if (chatId != null &&
            messageId != null &&
            id != null &&
            payload is Map<String, dynamic> &&
            payload['@type'] == 'callbackQueryPayloadData') {
          final encoded = _nonEmptyString(payload['data']);
          if (encoded != null) {
            try {
              _updates.add(
                TelegramCallbackQueryUpdate(
                  id: id,
                  chatId: ChatId(chatId),
                  messageId: messageId,
                  data: base64Decode(encoded),
                ),
              );
            } on FormatException {
              // Ignore malformed callback bytes from an unsupported update.
            }
          }
        }
      case 'updateMessageIsPinned':
        final chatId = _asInt(update['chat_id']);
        final messageId = _asInt(update['message_id']);
        if (chatId != null && messageId != null) {
          _updates.add(
            TelegramMessagePinnedUpdate(
              chatId: ChatId(chatId),
              messageId: messageId,
              isPinned: update['is_pinned'] == true,
            ),
          );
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
            final failedMessage = message is Map<String, dynamic>
                ? message
                : null;
            _updates.add(
              TelegramMessageStatusUpdate(
                chatId: ChatId(chatId),
                messageId: oldMessageId,
                status: TelegramMessageStatus.failed,
                canRetry: _messageCanRetry(failedMessage),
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

  TelegramChatActivityKind? _mapChatActivity(Object? action) {
    if (action is! Map<String, dynamic>) return null;
    return switch (action['@type']) {
      'chatActionTyping' => TelegramChatActivityKind.typing,
      'chatActionRecordingVoiceNote' =>
        TelegramChatActivityKind.recordingVoiceNote,
      'chatActionUploadingPhoto' => TelegramChatActivityKind.uploadingPhoto,
      'chatActionUploadingVideo' => TelegramChatActivityKind.uploadingVideo,
      'chatActionUploadingDocument' =>
        TelegramChatActivityKind.uploadingDocument,
      'chatActionChoosingSticker' => TelegramChatActivityKind.choosingSticker,
      'chatActionCancel' => null,
      _ => null,
    };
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
        if (!_notificationApiRequested) {
          _notificationApiRequested = true;
          unawaited(_enableNotificationApi());
        }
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
        'use_secret_chats': configuration.useSecretChats,
        'api_id': configuration.apiId,
        'api_hash': configuration.apiHash,
        'system_language_code': configuration.systemLanguageCode,
        'device_model': configuration.deviceModel,
        'system_version': configuration.systemVersion,
        'application_version': configuration.applicationVersion,
      });
    } on TdLibRequestException catch (error) {
      debugPrint(
        '[Sanovabase TDLib] request=${error.requestType} failed; '
        'code=${error.code}; reason=${_safeDiagnosticMessage(error.message)}',
      );
      _setAuthorizationState(
        TelegramAuthorizationFailure(
          code: error.code,
          diagnosticCode: _authorizationDiagnosticCode(error),
        ),
      );
    }
  }

  Future<void> _enableNotificationApi() async {
    try {
      await _request({
        '@type': 'setOption',
        'name': 'notification_group_count_max',
        'value': {'@type': 'optionValueInteger', 'value': 25},
      });
    } on Object {
      _notificationApiRequested = false;
    }
  }

  void _handleActiveNotifications(Map<String, dynamic> update) {
    final groups = update['groups'];
    if (groups is! List<Object?>) return;
    for (final value in groups) {
      if (value is! Map<String, dynamic>) continue;
      final notifications = value['notifications'];
      if (notifications is! List<Object?>) continue;
      for (final notification in notifications) {
        if (notification is Map<String, dynamic>) {
          _emitNotification(notification);
        }
      }
    }
  }

  void _handleNotificationGroup(Map<String, dynamic> update) {
    final removedIds = update['removed_notification_ids'];
    if (removedIds is List<Object?>) {
      for (final value in removedIds) {
        final id = _asInt(value);
        if (id != null && id > 0) {
          _updates.add(TelegramNotificationRemovedUpdate(id));
        }
      }
    }
    final notifications = update['added_notifications'];
    if (notifications is! List<Object?>) return;
    for (final notification in notifications) {
      if (notification is Map<String, dynamic>) {
        _emitNotification(notification);
      }
    }
  }

  void _emitNotification(Map<String, dynamic> notification) {
    final id = _asInt(notification['id']);
    final type = notification['type'];
    if (id == null ||
        id <= 0 ||
        type is! Map<String, dynamic> ||
        (type['@type'] != 'notificationTypeNewMessage' &&
            type['@type'] != 'notificationTypeNewPushMessage')) {
      return;
    }
    _updates.add(TelegramIncomingNotificationUpdate(notificationId: id));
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

    final mapped = _mapMessage(
      message,
      delivery: message['is_from_offline'] == true || !_liveUpdates
          ? TelegramUpdateDelivery.synchronized
          : TelegramUpdateDelivery.live,
    );
    if (mapped != null) _updates.add(mapped);
  }

  TelegramMessageUpdate? _mapMessage(
    Map<String, dynamic> message, {
    required TelegramUpdateDelivery delivery,
  }) {
    final content = message['content'];
    if (content is! Map<String, dynamic>) return null;
    final mappedContent = _mapMessageContent(content);
    final chatId = _asInt(message['chat_id']);
    final messageId = _asInt(message['id']);
    if (chatId == null || messageId == null) return null;
    final isOutgoing = message['is_outgoing'] == true;
    _messageDirections[(chatId, messageId)] = isOutgoing;
    final media = mappedContent?.media;
    final poll = mappedContent?.poll;
    final replyMarkup = _mapReplyMarkup(message['reply_markup']);
    final serviceMessage = _mapServiceMessage(content, message['sender_id']);
    if (media?.thumbnailFileId case final thumbnailFileId?) {
      if (media?.thumbnailLocalPath == null) {
        _downloadFileInBackground(thumbnailFileId);
      }
    }
    return TelegramMessageUpdate(
      chatId: ChatId(chatId),
      messageId: messageId,
      text: mappedContent?.text ?? '',
      entities: mappedContent?.entities ?? const [],
      media: mappedContent?.media,
      unsupportedContentType: mappedContent == null && serviceMessage == null
          ? _asString(content['@type'])
          : null,
      sender: _mapSender(message['sender_id']),
      dateUnixSeconds: _asInt(message['date']),
      isOutgoing: isOutgoing,
      delivery: delivery,
      isSecretChat: _chatSummaries[chatId]?.kind == TelegramChatKind.secretChat,
      status: _messageStatus(message),
      mediaAlbumId: _positiveInt(message['media_album_id']),
      canRetry: _messageCanRetry(message),
      reactions: _mapMessageReactions(message['interaction_info']),
      isPinned: message['is_pinned'] == true,
      replyToMessageId: _replyToMessageId(message['reply_to']),
      poll: poll,
      replyMarkup: replyMarkup,
      serviceMessage: serviceMessage,
      messageThreadId: _positiveInt(message['message_thread_id']),
    );
  }

  static TelegramReplyMarkup? _mapReplyMarkup(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['@type'] != 'replyMarkupInlineKeyboard') {
      return null;
    }
    final rawRows = value['rows'];
    if (rawRows is! List<Object?>) return null;
    final rows = <List<TelegramInlineButton>>[];
    for (final rawRow in rawRows) {
      if (rawRow is! List<Object?>) continue;
      final row = <TelegramInlineButton>[];
      for (final rawButton in rawRow) {
        if (rawButton is! Map<String, dynamic>) continue;
        final text = _nonEmptyString(rawButton['text']);
        final type = rawButton['type'];
        if (text == null || type is! Map<String, dynamic>) continue;
        switch (type['@type']) {
          case 'inlineKeyboardButtonTypeCallback':
            final encoded = _nonEmptyString(type['data']);
            if (encoded == null) continue;
            try {
              row.add(
                TelegramInlineButton(
                  text: text,
                  kind: TelegramInlineButtonKind.callback,
                  data: base64Decode(encoded),
                ),
              );
            } on FormatException {
              // Unsupported callback payloads stay hidden.
            }
          case 'inlineKeyboardButtonTypeUrl':
            final url = _nonEmptyString(type['url']);
            if (url != null) {
              row.add(
                TelegramInlineButton(
                  text: text,
                  kind: TelegramInlineButtonKind.url,
                  url: url,
                ),
              );
            }
          case 'inlineKeyboardButtonTypeWebApp':
            final url = _nonEmptyString(type['url']);
            if (url != null) {
              row.add(
                TelegramInlineButton(
                  text: text,
                  kind: TelegramInlineButtonKind.webApp,
                  url: url,
                ),
              );
            }
        }
      }
      if (row.isNotEmpty) rows.add(List.unmodifiable(row));
    }
    return rows.isEmpty
        ? null
        : TelegramReplyMarkup(rows: List.unmodifiable(rows));
  }

  List<TelegramMessageReaction> _mapMessageReactions(Object? interactionInfo) {
    if (interactionInfo is! Map<String, dynamic>) return const [];
    final reactionsInfo = interactionInfo['reactions'];
    if (reactionsInfo is! Map<String, dynamic>) return const [];
    final values = reactionsInfo['reactions'];
    if (values is! List<Object?>) return const [];
    final mapped = <TelegramMessageReaction>[];
    for (final value in values) {
      if (value is! Map<String, dynamic>) continue;
      final type = value['type'];
      if (type is! Map<String, dynamic>) continue;
      final mappedType = _mapReactionType(type);
      if (mappedType == null) continue;
      mapped.add(
        TelegramMessageReaction(
          kind: mappedType.kind,
          value: mappedType.value,
          totalCount: _asInt(value['total_count']) ?? 0,
          isChosen: value['is_chosen'] == true,
        ),
      );
    }
    return List.unmodifiable(mapped);
  }

  int? _replyToMessageId(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    if (value['@type'] != 'messageReplyToMessage') return null;
    return _asInt(value['message_id']);
  }

  TelegramAvailableReaction? _mapReactionType(Map<String, dynamic> type) {
    switch (type['@type']) {
      case 'reactionTypeEmoji':
        final emoji = _asString(type['emoji']);
        return emoji.isEmpty
            ? null
            : TelegramAvailableReaction(
                kind: TelegramMessageReactionKind.emoji,
                value: emoji,
              );
      case 'reactionTypeCustomEmoji':
        final id = _asString(type['custom_emoji_id']);
        return id.isEmpty
            ? null
            : TelegramAvailableReaction(
                kind: TelegramMessageReactionKind.customEmoji,
                value: id,
              );
      default:
        return null;
    }
  }

  Map<String, dynamic> _reactionTypeJson(
    TelegramMessageReactionKind kind,
    String value,
  ) => switch (kind) {
    TelegramMessageReactionKind.emoji => {
      '@type': 'reactionTypeEmoji',
      'emoji': value,
    },
    TelegramMessageReactionKind.customEmoji => {
      '@type': 'reactionTypeCustomEmoji',
      'custom_emoji_id': value,
    },
  };

  void _handleSendSucceeded(int oldMessageId, Map<String, dynamic> message) {
    final chatId = _asInt(message['chat_id']);
    final messageId = _asInt(message['id']);
    final content = message['content'];
    if (chatId == null ||
        messageId == null ||
        content is! Map<String, dynamic>) {
      return;
    }
    final mappedContent = _mapMessageContent(content);
    final serviceMessage = _mapServiceMessage(content, message['sender_id']);
    _messageDirections.remove((chatId, oldMessageId));
    _messageDirections[(chatId, messageId)] = true;
    _updates.add(
      TelegramMessageIdentityChangedUpdate(
        chatId: ChatId(chatId),
        oldMessageId: oldMessageId,
        message: TelegramMessageUpdate(
          chatId: ChatId(chatId),
          messageId: messageId,
          text: mappedContent?.text ?? '',
          entities: mappedContent?.entities ?? const [],
          media: mappedContent?.media,
          unsupportedContentType:
              mappedContent == null && serviceMessage == null
              ? _asString(content['@type'])
              : null,
          sender: _mapSender(message['sender_id']),
          dateUnixSeconds: _asInt(message['date']),
          isOutgoing: true,
          delivery: _liveUpdates
              ? TelegramUpdateDelivery.live
              : TelegramUpdateDelivery.synchronized,
          isSecretChat:
              _chatSummaries[chatId]?.kind == TelegramChatKind.secretChat,
          status: TelegramMessageStatus.sent,
          mediaAlbumId: _positiveInt(message['media_album_id']),
          canRetry: false,
          reactions: _mapMessageReactions(message['interaction_info']),
          isPinned: message['is_pinned'] == true,
          replyToMessageId: _replyToMessageId(message['reply_to']),
          serviceMessage: serviceMessage,
          messageThreadId: _positiveInt(message['message_thread_id']),
        ),
      ),
    );
  }

  Future<void> _handleMessageContentUpdate(
    int chatId,
    int messageId,
    Map<String, dynamic> content,
  ) async {
    final mappedContent = _mapMessageContent(content);
    final serviceMessage = _mapServiceMessage(content, null);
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
        text: mappedContent?.text ?? '',
        entities: mappedContent?.entities ?? const [],
        media: mappedContent?.media,
        unsupportedContentType: mappedContent == null && serviceMessage == null
            ? _asString(content['@type'])
            : null,
        serviceMessage: serviceMessage,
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

  void _completeSendFailed(_SendAttempt attempt, {bool notifyWaiter = true}) {
    if (attempt.receipt != null || attempt.confirmedNotSent) {
      return;
    }
    attempt.confirmedNotSent = true;
    // A request-level error is already reported by the request future and has
    // no waiter attached to this completion future yet. Update-level failures
    // do have a waiter and must complete it with the authoritative rejection.
    if (notifyWaiter && !attempt.completion.isCompleted) {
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

  static Map<String, dynamic> _inputMessagePoll({
    required String question,
    required List<String> options,
    required bool isAnonymous,
    required bool allowsMultipleAnswers,
    required bool allowsRevoting,
    required bool isQuiz,
    required int? correctOptionId,
    required String explanation,
  }) => {
    '@type': 'inputMessagePoll',
    'question': _formattedText(question),
    'options': [
      for (final option in options)
        {
          '@type': 'inputPollOption',
          'text': _formattedText(option),
          'media': null,
        },
    ],
    'description': _formattedText(''),
    'media': null,
    'is_anonymous': isAnonymous,
    'allows_multiple_answers': allowsMultipleAnswers,
    'allows_revoting': allowsRevoting,
    'members_only': false,
    'country_codes': <String>[],
    'shuffle_options': false,
    'hide_results_until_closes': false,
    'type': isQuiz
        ? {
            '@type': 'inputPollTypeQuiz',
            'correct_option_ids': [correctOptionId],
            'explanation': _formattedText(explanation),
            'explanation_media': null,
          }
        : {'@type': 'inputPollTypeRegular', 'allow_adding_options': false},
    'open_period': 0,
    'close_date': 0,
    'is_closed': false,
  };

  static Map<String, dynamic> _formattedText(String text) => {
    '@type': 'formattedText',
    'text': text,
    'entities': <Object?>[],
  };

  Future<void> _sendStoryAction(String type, ChatId chatId, int storyId) async {
    _requirePositiveId(chatId.value, 'posterChatId');
    _requirePositiveId(storyId, 'storyId');
    await _request({
      '@type': type,
      'story_poster_chat_id': chatId.value,
      'story_id': storyId,
    });
  }

  static void _requirePositiveId(int value, String name) {
    if (value <= 0) throw ArgumentError.value(value, name);
  }

  static Map<String, dynamic> _storyPrivacyJson(TelegramStoryPrivacy privacy) =>
      switch (privacy) {
        TelegramStoryPrivacy.everyone => {
          '@type': 'storyPrivacySettingsEveryone',
          'except_user_ids': <int>[],
        },
        TelegramStoryPrivacy.contacts => {
          '@type': 'storyPrivacySettingsContacts',
          'except_user_ids': <int>[],
        },
        TelegramStoryPrivacy.closeFriends => {
          '@type': 'storyPrivacySettingsCloseFriends',
        },
        TelegramStoryPrivacy.selectedUsers => {
          '@type': 'storyPrivacySettingsSelectedUsers',
          'user_ids': <int>[],
        },
      };

  TelegramStory? _mapStory(Map<String, dynamic> raw) {
    final posterChatId = _asInt(raw['poster_chat_id']);
    final storyId = _asInt(raw['id']);
    final content = raw['content'];
    if (posterChatId == null ||
        storyId == null ||
        content is! Map<String, dynamic>) {
      return null;
    }
    final contentType = content['@type'];
    final media = switch (contentType) {
      'storyContentPhoto' => _storyPhotoFile(content['photo']),
      'storyContentVideo' => _storyVideoFile(content['video']),
      _ => null,
    };
    final kind = switch (contentType) {
      'storyContentPhoto' => TelegramStoryContentKind.photo,
      'storyContentVideo' => TelegramStoryContentKind.video,
      'storyContentLive' => TelegramStoryContentKind.live,
      _ => TelegramStoryContentKind.unsupported,
    };
    final caption = raw['caption'];
    final privacy = raw['privacy_settings'];
    return TelegramStory(
      posterChatId: ChatId(posterChatId),
      storyId: storyId,
      dateUnixSeconds: _asInt(raw['date']) ?? 0,
      contentKind: kind,
      caption: caption is Map<String, dynamic>
          ? _asString(caption['text'])
          : '',
      isBeingPosted: raw['is_being_posted'] == true,
      isBeingEdited: raw['is_being_edited'] == true,
      isEdited: raw['is_edited'] == true,
      isPostedToChatPage: raw['is_posted_to_chat_page'] == true,
      isVisibleOnlyForSelf: raw['is_visible_only_for_self'] == true,
      canBeDeleted: raw['can_be_deleted'] == true,
      canBeEdited: raw['can_be_edited'] == true,
      canBeReplied: raw['can_be_replied'] == true,
      canSetPrivacySettings: raw['can_set_privacy_settings'] == true,
      canTogglePostedToChatPage:
          raw['can_toggle_is_posted_to_chat_page'] == true,
      mediaFileId: media?.$1,
      mediaLocalPath: media?.$2,
      mediaThumbnailFileId: media?.$3,
      mediaThumbnailLocalPath: media?.$4,
      viewCount: _asInt(raw['interaction_info']?['view_count']) ?? 0,
      reactionCount: _asInt(raw['interaction_info']?['reaction_count']) ?? 0,
      chosenReactionType: _storyReactionType(raw['chosen_reaction_type']),
      privacy: _mapStoryPrivacy(privacy),
    );
  }

  Future<TelegramSecretChat> _loadSecretChatFromChat(
    Map<String, dynamic> chat,
  ) async {
    final type = chat['type'];
    if (type is! Map<String, dynamic> || type['@type'] != 'chatTypeSecret') {
      throw const TdJsonProtocolException('secret_chat_response_invalid');
    }
    final secretChatId = _asInt(type['secret_chat_id']);
    if (secretChatId == null) {
      throw const TdJsonProtocolException('secret_chat_id_missing');
    }
    final raw = await _request({
      '@type': 'getSecretChat',
      'secret_chat_id': secretChatId,
    });
    final mapped = _mapSecretChat(raw);
    if (mapped == null) {
      throw const TdJsonProtocolException('secret_chat_invalid');
    }
    return mapped;
  }

  static TelegramSecretChat? _mapSecretChat(Map<String, dynamic> raw) {
    final id = _asInt(raw['id']);
    final userId = _asInt(raw['user_id']);
    final state = raw['state'];
    if (id == null || userId == null || state is! Map<String, dynamic>) {
      return null;
    }
    final mappedState = switch (state['@type']) {
      'secretChatStatePending' => TelegramSecretChatState.pending,
      'secretChatStateReady' => TelegramSecretChatState.ready,
      'secretChatStateClosed' => TelegramSecretChatState.closed,
      _ => null,
    };
    if (mappedState == null) return null;
    final hash = raw['key_hash'];
    return TelegramSecretChat(
      id: id,
      userId: userId,
      state: mappedState,
      isOutbound: raw['is_outbound'] == true,
      keyHash: hash is List<Object?>
          ? hash.whereType<int>().toList(growable: false)
          : const [],
      layer: _asInt(raw['layer']) ?? 0,
    );
  }

  static (int?, String?, int?, String?)? _storyPhotoFile(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final sizes = value['sizes'];
    if (sizes is! List<Object?> || sizes.isEmpty) return null;
    final size = sizes.last;
    if (size is! Map<String, dynamic>) return null;
    return _storyFile(size['photo']);
  }

  static (int?, String?, int?, String?)? _storyVideoFile(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return _storyFile(value['video']);
  }

  static (int?, String?, int?, String?) _storyFile(Object? value) {
    if (value is! Map<String, dynamic>) return (null, null, null, null);
    final local = value['local'];
    final localPath =
        local is Map<String, dynamic> &&
            local['is_downloading_completed'] == true
        ? _nonEmptyString(local['path'])
        : null;
    return (_asInt(value['id']), localPath, null, null);
  }

  static TelegramStoryPrivacy? _mapStoryPrivacy(Object? value) =>
      value is! Map<String, dynamic>
      ? null
      : switch (value['@type']) {
          'storyPrivacySettingsEveryone' => TelegramStoryPrivacy.everyone,
          'storyPrivacySettingsContacts' => TelegramStoryPrivacy.contacts,
          'storyPrivacySettingsCloseFriends' =>
            TelegramStoryPrivacy.closeFriends,
          'storyPrivacySettingsSelectedUsers' =>
            TelegramStoryPrivacy.selectedUsers,
          _ => null,
        };

  static String? _storyReactionType(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return _nonEmptyString(value['emoji']);
  }

  static Map<String, dynamic> _inputMessageMedia(TelegramOutgoingMedia media) {
    final inputFile = {'@type': 'inputFileLocal', 'path': media.path};
    final caption = {
      '@type': 'formattedText',
      'text': media.caption,
      'entities': <Object?>[],
    };
    return switch (media.kind) {
      TelegramMediaKind.photo => {
        '@type': 'inputMessagePhoto',
        'photo': inputFile,
        'thumbnail': null,
        'added_sticker_file_ids': <Object?>[],
        'width': 0,
        'height': 0,
        'caption': caption,
        'show_caption_above_media': false,
        'self_destruct_type': _selfDestructType(media.selfDestructSeconds),
        'has_spoiler': false,
      },
      TelegramMediaKind.video when media.isVideoNote => {
        '@type': 'inputMessageVideoNote',
        'video_note': {
          '@type': 'inputVideoNote',
          'video_note': inputFile,
          'thumbnail': null,
          'added_sticker_file_ids': <Object?>[],
          'duration': media.durationSeconds ?? 0,
          'length': media.videoLength ?? 0,
        },
        'caption': caption,
        'self_destruct_type': _selfDestructType(media.selfDestructSeconds),
      },
      TelegramMediaKind.video => {
        '@type': 'inputMessageVideo',
        'video': inputFile,
        'thumbnail': null,
        'cover': null,
        'start_timestamp': 0,
        'added_sticker_file_ids': <Object?>[],
        'duration': 0,
        'width': 0,
        'height': 0,
        'supports_streaming': true,
        'caption': caption,
        'show_caption_above_media': false,
        'self_destruct_type': _selfDestructType(media.selfDestructSeconds),
        'has_spoiler': false,
      },
      TelegramMediaKind.audio => {
        '@type': 'inputMessageAudio',
        'audio': inputFile,
        'album_cover_thumbnail': null,
        'duration': 0,
        'title': media.fileName,
        'performer': '',
        'caption': caption,
      },
      TelegramMediaKind.voiceNote => {
        '@type': 'inputMessageVoiceNote',
        'voice_note': {
          '@type': 'inputVoiceNote',
          'voice_note': inputFile,
          'duration': media.durationSeconds ?? 0,
          'waveform': '',
        },
        'caption': caption,
        'self_destruct_type': _selfDestructType(media.selfDestructSeconds),
      },
      _ => {
        '@type': 'inputMessageDocument',
        'document': inputFile,
        'thumbnail': null,
        'disable_content_type_detection': false,
        'caption': caption,
        'self_destruct_type': null,
        'has_spoiler': false,
      },
    };
  }

  static Map<String, dynamic>? _selfDestructType(int? seconds) {
    if (seconds == null) return null;
    if (seconds < 0 || seconds > 60) {
      throw ArgumentError.value(seconds, 'selfDestructSeconds');
    }
    return {
      '@type': 'messageSelfDestructTypeTimer',
      'self_destruct_time': seconds,
    };
  }

  void _emitLocalFileUpdate(Map<String, dynamic> file) {
    final fileId = _asInt(file['id']);
    final local = file['local'];
    final remote = file['remote'];
    if (fileId == null || local is! Map<String, dynamic>) return;
    final totalSize =
        _asInt(file['size']) ?? _asInt(file['expected_size']) ?? 0;
    final downloadedSize = _asInt(local['downloaded_size']) ?? 0;
    final remoteMap = remote is Map<String, dynamic> ? remote : null;
    final uploadedSize = _asInt(remoteMap?['uploaded_size']) ?? 0;
    int? percent(int value) =>
        totalSize > 0 ? (value * 100 / totalSize).round().clamp(0, 100) : null;
    _updates.add(
      TelegramLocalFileUpdate(
        fileId: fileId,
        localPath: _asString(local['path']),
        isDownloadingCompleted: local['is_downloading_completed'] == true,
        isDownloadingActive: local['is_downloading_active'] == true,
        downloadProgressPercent: percent(downloadedSize),
        isUploadingActive: remoteMap?['is_uploading_active'] == true,
        uploadProgressPercent: percent(uploadedSize),
      ),
    );
    if (local['is_downloading_completed'] == true) {
      final key = _senderAvatarFileIds[fileId];
      final path = _nonEmptyString(local['path']);
      if (key != null && path != null) {
        _senderAvatarPaths[key] = path;
        _emitSenderProfile(key);
      }
      if (path != null) {
        final greeting = _greetingSticker;
        if (greeting?.fileId == fileId && greeting?.localPath != path) {
          final updated = greeting!.copyWith(localPath: path);
          _greetingSticker = updated;
          _updates.add(TelegramGreetingStickerUpdate(updated));
        }
        for (final entry in _chatSummaries.entries.toList(growable: false)) {
          final background = entry.value.background;
          if (background?.fileId != fileId || background?.localPath != null) {
            continue;
          }
          final summary = entry.value.copyWith(
            background: background!.copyWith(localPath: path),
          );
          _chatSummaries[entry.key] = summary;
          _updates.add(TelegramChatSummaryUpdate(summary));
        }
      }
    }
  }

  TelegramMessageSender? _mapSender(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final kind = switch (value['@type']) {
      'messageSenderUser' => TelegramSenderKind.user,
      'messageSenderChat' => TelegramSenderKind.chat,
      _ => null,
    };
    if (kind == null) return null;
    final id = _asInt(
      kind == TelegramSenderKind.user ? value['user_id'] : value['chat_id'],
    );
    if (id == null ||
        (kind == TelegramSenderKind.user && id <= 0) ||
        (kind == TelegramSenderKind.chat && id == 0)) {
      return null;
    }
    final key = (kind, id);
    if (!_senderNames.containsKey(key) && !_senderLookups.containsKey(key)) {
      final lookup = _resolveSenderName(key);
      _senderLookups[key] = lookup;
      unawaited(lookup.whenComplete(() => _senderLookups.remove(key)));
    }
    return TelegramMessageSender(
      kind: kind,
      id: id,
      displayName: _senderNames[key],
      avatarLocalPath: _senderAvatarPaths[key],
    );
  }

  Future<void> _resolveSenderName((TelegramSenderKind, int) key) async {
    try {
      if (key.$1 == TelegramSenderKind.user) {
        final user = await _request({'@type': 'getUser', 'user_id': key.$2});
        _recordUserName(user);
      } else {
        final chat = await _request({'@type': 'getChat', 'chat_id': key.$2});
        final title = _nonEmptyString(chat['title']);
        if (title != null) _recordSenderName(key, title);
      }
    } on Object {
      // The sender ID remains in the message if a profile is unavailable.
    }
  }

  void _recordUserName(Map<String, dynamic> user) {
    final id = _asInt(user['id']);
    if (id == null || id <= 0) return;
    final name =
        '${_asString(user['first_name'])} '
                '${_asString(user['last_name'])}'
            .trim();
    if (name.isEmpty) return;
    final key = (TelegramSenderKind.user, id);
    final photo = user['profile_photo'];
    final small = photo is Map<String, dynamic> ? photo['small'] : null;
    final fileId = small is Map<String, dynamic> ? _asInt(small['id']) : null;
    final local = small is Map<String, dynamic> ? small['local'] : null;
    final localPath =
        local is Map<String, dynamic> &&
            local['is_downloading_completed'] == true
        ? _nonEmptyString(local['path'])
        : null;
    if (fileId != null) {
      _senderAvatarFileIds[fileId] = key;
      if (localPath != null) {
        _senderAvatarPaths[key] = localPath;
      } else {
        unawaited(_downloadSenderAvatar(fileId));
      }
    }
    _recordSenderName(key, name);
  }

  static TelegramUserPresence _mapUserPresence(Map<String, dynamic> status) =>
      switch (status['@type']) {
        'userStatusOnline' => const TelegramUserPresence(
          TelegramUserPresenceKind.online,
        ),
        'userStatusOffline' => TelegramUserPresence(
          TelegramUserPresenceKind.offline,
          lastSeenUnixSeconds: _asInt(status['was_online']),
        ),
        'userStatusRecently' => const TelegramUserPresence(
          TelegramUserPresenceKind.recently,
        ),
        'userStatusLastWeek' => const TelegramUserPresence(
          TelegramUserPresenceKind.lastWeek,
        ),
        'userStatusLastMonth' => const TelegramUserPresence(
          TelegramUserPresenceKind.lastMonth,
        ),
        _ => const TelegramUserPresence(TelegramUserPresenceKind.empty),
      };

  void _recordSenderName((TelegramSenderKind, int) key, String name) {
    if (_senderNames[key] == name) return;
    _senderNames[key] = name;
    _emitSenderProfile(key);
  }

  void _emitSenderProfile((TelegramSenderKind, int) key) {
    if (!_updates.isClosed) {
      _updates.add(
        TelegramSenderNameUpdate(
          kind: key.$1,
          id: key.$2,
          displayName: _senderNames[key] ?? '',
          avatarLocalPath: _senderAvatarPaths[key],
        ),
      );
    }
  }

  Future<void> _downloadSenderAvatar(int fileId) async {
    try {
      await downloadFile(fileId);
    } on Object {
      // Sender names remain available when Telegram hides the profile photo.
    }
  }

  static TelegramPoll? _mapPoll(Map<String, dynamic> value) {
    final id = _asInt(value['id']);
    final question = _mapFormattedText(value['question']);
    final options = value['options'];
    if (id == null || options is! List<Object?>) return null;
    final mappedOptions = <TelegramPollOption>[];
    for (final option in options) {
      if (option is! Map<String, dynamic>) continue;
      final optionId = _nonEmptyString(option['id']);
      if (optionId == null) continue;
      mappedOptions.add(
        TelegramPollOption(
          id: optionId,
          text: _mapFormattedText(option['text']).text,
          voterCount: _asInt(option['voter_count']) ?? 0,
          votePercentage: _asInt(option['vote_percentage']) ?? 0,
          isChosen: option['is_chosen'] == true,
          isBeingChosen: option['is_being_chosen'] == true,
        ),
      );
    }
    final type = value['type'];
    final isQuiz =
        type is Map<String, dynamic> && type['@type'] == 'pollTypeQuiz';
    final quizType = isQuiz ? type : null;
    final correctOptionIds =
        (quizType?['correct_option_ids'] as List<Object?>?)
            ?.map(_asInt)
            .whereType<int>()
            .toList(growable: false) ??
        const <int>[];
    final explanation = quizType == null
        ? null
        : _mapFormattedText(quizType['explanation']).text;
    return TelegramPoll(
      id: id,
      question: question.text,
      options: List.unmodifiable(mappedOptions),
      totalVoterCount: _asInt(value['total_voter_count']) ?? 0,
      isAnonymous: value['is_anonymous'] == true,
      allowsMultipleAnswers: value['allows_multiple_answers'] == true,
      allowsRevoting: value['allows_revoting'] == true,
      canSeeResults: value['can_see_results'] == true,
      isClosed: value['is_closed'] == true,
      isQuiz: isQuiz,
      correctOptionIds: correctOptionIds,
      explanation: explanation?.isEmpty == true ? null : explanation,
    );
  }

  static ({
    String text,
    List<TelegramTextEntity> entities,
    TelegramMediaAttachment? media,
    TelegramPoll? poll,
  })?
  _mapMessageContent(Map<String, dynamic> content) {
    switch (content['@type']) {
      case 'messageText':
        final formatted = _mapFormattedText(content['text']);
        final webPage = content['web_page'];
        final webPageMap = webPage is Map<String, dynamic> ? webPage : null;
        final previewPhoto = webPageMap == null
            ? null
            : _mapPhoto(webPageMap['photo']);
        final previewUrl = webPageMap == null
            ? null
            : _nonEmptyString(webPageMap['url']);
        final previewTitle = webPageMap == null
            ? null
            : _nonEmptyString(webPageMap['title']);
        final previewDescription = webPageMap == null
            ? null
            : _nonEmptyString(webPageMap['description']);
        final previewSiteName = webPageMap == null
            ? null
            : _nonEmptyString(webPageMap['site_name']);
        return (
          text: formatted.text,
          entities: formatted.entities,
          media: previewUrl == null
              ? null
              : TelegramMediaAttachment(
                  kind: TelegramMediaKind.document,
                  fileName: previewTitle ?? previewUrl,
                  thumbnailFileId: previewPhoto?.thumbnailFileId,
                  thumbnailLocalPath: previewPhoto?.thumbnailLocalPath,
                  webPageUrl: previewUrl,
                  webPageSiteName: previewSiteName,
                  webPageTitle: previewTitle,
                  webPageDescription: previewDescription,
                ),
          poll: null,
        );
      case 'messagePoll':
        final rawPoll = content['poll'];
        final poll = rawPoll is Map<String, dynamic> ? _mapPoll(rawPoll) : null;
        final description = _mapFormattedText(content['description']);
        return (
          text: description.text,
          entities: description.entities,
          media: null,
          poll: poll,
        );
      case 'messageChecklist':
        final checklist = content['list'];
        if (checklist is! Map<String, dynamic>) return null;
        final title = _mapFormattedText(checklist['title']).text;
        final rawTasks = checklist['tasks'];
        final tasks = rawTasks is List<Object?>
            ? rawTasks
                  .whereType<Map<String, dynamic>>()
                  .map((task) => _mapFormattedText(task['text']).text)
                  .where((text) => text.isNotEmpty)
                  .toList(growable: false)
            : const <String>[];
        return (
          text: [
            title,
            ...tasks.map((task) => '☐ $task'),
          ].where((part) => part.isNotEmpty).join('\n'),
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messagePhoto':
        final photo = content['photo'];
        final caption = _mapFormattedText(content['caption']);
        return (
          text: caption.text,
          entities: caption.entities,
          media: _mapPhoto(photo),
          poll: null,
        );
      case 'messageVideo':
        return _mapNamedMedia(
          content,
          field: 'video',
          fileField: 'video',
          kind: TelegramMediaKind.video,
        );
      case 'messageVideoNote':
        return _mapNamedMedia(
          content,
          field: 'video_note',
          fileField: 'video',
          kind: TelegramMediaKind.video,
        );
      case 'messageDocument':
        return _mapNamedMedia(
          content,
          field: 'document',
          fileField: 'document',
          kind: TelegramMediaKind.document,
        );
      case 'messageAudio':
        return _mapNamedMedia(
          content,
          field: 'audio',
          fileField: 'audio',
          kind: TelegramMediaKind.audio,
        );
      case 'messageVoiceNote':
        return _mapNamedMedia(
          content,
          field: 'voice_note',
          fileField: 'voice',
          kind: TelegramMediaKind.voiceNote,
        );
      case 'messageAnimation':
        return _mapNamedMedia(
          content,
          field: 'animation',
          fileField: 'animation',
          kind: TelegramMediaKind.animation,
        );
      case 'messageSticker':
        final sticker = content['sticker'];
        if (sticker is! Map<String, dynamic>) return null;
        final mapped = _mapSticker(sticker);
        final file = sticker['sticker'];
        final fileMap = file is Map<String, dynamic> ? file : null;
        final local = fileMap?['local'];
        final localMap = local is Map<String, dynamic> ? local : null;
        return (
          text: mapped.emoji,
          entities: const [],
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.sticker,
            fileId: mapped.fileId,
            fileName: 'sticker',
            mimeType: mapped.isVideo ? 'video/webm' : 'image/webp',
            width: mapped.width,
            height: mapped.height,
            localPath:
                localMap != null && localMap['is_downloading_completed'] == true
                ? _nonEmptyString(localMap['path'])
                : null,
            stickerEmoji: mapped.emoji,
            stickerSetId: mapped.setId,
            isCustomEmoji: mapped.isCustomEmoji,
          ),
          poll: null,
        );
      case 'messageContact':
        final contact = content['contact'];
        if (contact is! Map<String, dynamic>) return null;
        final firstName = _asString(contact['first_name']).trim();
        final lastName = _asString(contact['last_name']).trim();
        final name = [
          firstName,
          lastName,
        ].where((part) => part.isNotEmpty).join(' ');
        return (
          text: '',
          entities: const [],
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.contact,
            fileName: name.isEmpty ? 'Contact' : name,
            contactName: name.isEmpty ? null : name,
            contactPhoneNumber: _nonEmptyString(contact['phone_number']),
          ),
          poll: null,
        );
      case 'messageLocation':
      case 'messageLiveLocation':
        final location = content['location'];
        if (location is! Map<String, dynamic>) return null;
        return (
          text: '',
          entities: const [],
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.location,
            latitude: _asDouble(location['latitude']),
            longitude: _asDouble(location['longitude']),
            isLiveLocation: content['@type'] == 'messageLiveLocation',
            locationExpiresIn: content['@type'] == 'messageLiveLocation'
                ? _asInt(content['expires_in'])
                : null,
          ),
          poll: null,
        );
      case 'messageVenue':
        final venue = content['venue'];
        if (venue is! Map<String, dynamic>) return null;
        final location = venue['location'];
        if (location is! Map<String, dynamic>) return null;
        final title = _nonEmptyString(venue['title']);
        final address = _nonEmptyString(venue['address']);
        return (
          text: '',
          entities: const [],
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.location,
            latitude: _asDouble(location['latitude']),
            longitude: _asDouble(location['longitude']),
            locationTitle: title,
            locationAddress: address,
          ),
          poll: null,
        );
      case 'messageAnimatedEmoji':
        final emoji = _asString(content['emoji']);
        return (text: emoji, entities: const [], media: null, poll: null);
      case 'messageDice':
        final emoji = _asString(content['emoji']);
        final value = _asInt(content['value']);
        return (
          text: value == null ? emoji : '$emoji $value',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageGame':
        final game = content['game'];
        if (game is! Map<String, dynamic>) return null;
        final title = _asString(game['title']).trim();
        final description = _asString(game['description']).trim();
        return (
          text: [
            title,
            description,
          ].where((part) => part.isNotEmpty).join('\n'),
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageInvoice':
        final product = content['product_info'];
        if (product is! Map<String, dynamic>) return null;
        final title = _asString(product['title']).trim();
        final description = _asString(product['description']).trim();
        final currency = _asString(content['currency']).trim();
        final totalAmount = _asInt(content['total_amount']);
        final total = totalAmount == null || currency.isEmpty
            ? ''
            : '$totalAmount $currency';
        return (
          text: [
            title,
            description,
            total,
          ].where((part) => part.isNotEmpty).join('\n'),
          entities: const [],
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.document,
            fileName: title.isEmpty ? 'Invoice' : title,
            invoiceTitle: title.isEmpty ? null : title,
            invoiceDescription: description.isEmpty ? null : description,
            invoiceCurrency: currency.isEmpty ? null : currency,
            invoiceTotalAmount: totalAmount,
          ),
          poll: null,
        );
      case 'messageStory':
        final storyId = _asInt(content['story_id']);
        return (
          text: storyId == null ? 'Story' : 'Story #$storyId',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageGift':
      case 'messageGiftedPremium':
      case 'messageGiftedStars':
      case 'messageGiftedTon':
      case 'messagePremiumGiftCode':
      case 'messageUpgradedGift':
        final label = switch (content['@type']) {
          'messageGift' => 'Gift received',
          'messageGiftedPremium' => 'Premium gift',
          'messageGiftedStars' => 'Stars gift',
          'messageGiftedTon' => 'TON gift',
          'messagePremiumGiftCode' => 'Premium gift code',
          _ => 'Gift upgraded',
        };
        return (text: label, entities: const [], media: null, poll: null);
      case 'messageGiveaway':
      case 'messageGiveawayCreated':
      case 'messageGiveawayCompleted':
      case 'messageGiveawayWinners':
      case 'messageGiveawayPrizeStars':
        final label = switch (content['@type']) {
          'messageGiveaway' => 'Giveaway',
          'messageGiveawayCreated' => 'Giveaway created',
          'messageGiveawayCompleted' => 'Giveaway completed',
          'messageGiveawayWinners' => 'Giveaway winners',
          _ => 'Giveaway prize',
        };
        return (text: label, entities: const [], media: null, poll: null);
      case 'messagePaymentSuccessful':
      case 'messagePaymentSuccessfulBot':
        return (
          text: 'Payment successful',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messagePaymentRefunded':
        return (
          text: 'Payment refunded',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageGameScore':
        return (
          text: 'Game score updated',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageSuggestedPostApprovalFailed':
      case 'messageSuggestedPostApproved':
      case 'messageSuggestedPostDeclined':
      case 'messageSuggestedPostPaid':
      case 'messageSuggestedPostRefunded':
        return (
          text: 'Suggested post updated',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageCall':
        final callLabel = content['is_video'] == true ? 'Video call' : 'Call';
        final duration = _asInt(content['duration']);
        return (
          text: duration == null || duration <= 0
              ? callLabel
              : '$callLabel · ${duration}s',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageGroupCall':
        final duration = _asInt(content['duration']);
        return (
          text: duration == null || duration <= 0
              ? 'Group call'
              : 'Group call · ${duration}s',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageVideoChatScheduled':
        return (
          text: 'Video chat scheduled',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageVideoChatStarted':
        return (
          text: 'Video chat started',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageVideoChatEnded':
        final duration = _asInt(content['duration']);
        return (
          text: duration == null || duration <= 0
              ? 'Video chat ended'
              : 'Video chat ended · ${duration}s',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageExpiredPhoto':
        return (
          text: 'Photo expired',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageExpiredVideo':
        return (
          text: 'Video expired',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageExpiredVideoNote':
        return (
          text: 'Video message expired',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageExpiredVoiceNote':
        return (
          text: 'Voice message expired',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messagePaidMedia':
        final caption = _mapFormattedText(content['caption']);
        final media = content['media'];
        final count = media is List<Object?> ? media.length : 0;
        final prefix = count == 0
            ? 'Paid media'
            : 'Paid media · $count item(s)';
        return (
          text: caption.text.isEmpty ? prefix : '$prefix\n${caption.text}',
          entities: caption.entities,
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.document,
            fileName: 'Paid media',
            paidMediaCount: count,
          ),
          poll: null,
        );
      case 'messageWebAppDataSent':
        final buttonText = _asString(content['button_text']).trim();
        return (
          text: buttonText.isEmpty
              ? 'Web App data sent'
              : 'Web App · $buttonText',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageWebAppDataReceived':
        final buttonText = _asString(content['button_text']).trim();
        return (
          text: buttonText.isEmpty
              ? 'Web App data received'
              : 'Web App · $buttonText',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageChatChangeTitle':
        final title = _asString(content['title']).trim();
        return (
          text: title.isEmpty ? 'Chat title changed' : 'Chat title: $title',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageChatChangePhoto':
        return (
          text: 'Chat photo changed',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageChatDeletePhoto':
        return (
          text: 'Chat photo removed',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageChatAddMembers':
        return (
          text: 'Members added',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageChatDeleteMember':
        return (
          text: 'Member removed',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messagePinMessage':
        return (
          text: 'Message pinned',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageForumTopicCreated':
        final name = _asString(content['name']).trim();
        return (
          text: name.isEmpty ? 'Forum topic created' : 'Topic: $name',
          entities: const [],
          media: null,
          poll: null,
        );
      case 'messageForumTopicEdited':
        final name = _asString(content['name']).trim();
        return (
          text: name.isEmpty ? 'Forum topic edited' : 'Topic renamed: $name',
          entities: const [],
          media: null,
          poll: null,
        );
      default:
        return null;
    }
  }

  TelegramServiceMessage? _mapServiceMessage(
    Map<String, dynamic> content,
    Object? senderId,
  ) {
    final sender = senderId is Map<String, dynamic> ? senderId : null;
    final senderUserId = sender?['user_id'];
    final isCurrentUser =
        senderUserId is int && _ownUserId != null && senderUserId == _ownUserId;
    final kind = switch (content['@type']) {
      'messageChatJoinByLink' => TelegramServiceMessageKind.joinedByInviteLink,
      'messageChatJoinByRequest' => TelegramServiceMessageKind.joinedByRequest,
      'messageScreenshotTaken' => TelegramServiceMessageKind.screenshotTaken,
      'messageContactRegistered' =>
        TelegramServiceMessageKind.contactRegistered,
      'messageCall' => TelegramServiceMessageKind.call,
      'messageGroupCall' => TelegramServiceMessageKind.groupCall,
      'messageVideoChatScheduled' =>
        TelegramServiceMessageKind.videoChatScheduled,
      'messageVideoChatStarted' => TelegramServiceMessageKind.videoChatStarted,
      'messageVideoChatEnded' => TelegramServiceMessageKind.videoChatEnded,
      'messageChatSetMessageAutoDeleteTimer' ||
      'messageAutoDeleteTimerChanged' ||
      'messageChatSetTheme' ||
      'messageChatSetBackground' ||
      'messageChatSetAccentColor' ||
      'messageChatSetEmojiStatus' ||
      'messageBasicGroupChatCreate' ||
      'messageSupergroupChatCreate' ||
      'messageChatUpgradeTo' ||
      'messageChatUpgradeFrom' ||
      'messageForumTopicIsClosedToggled' ||
      'messageForumTopicIsHiddenToggled' ||
      'messageChecklistTasksAdded' ||
      'messageChecklistTasksDone' ||
      'messageChatOwnerChanged' ||
      'messageChatOwnerLeft' ||
      'messageChatBoost' ||
      'messageInviteVideoChatParticipants' ||
      'messageProximityAlertTriggered' ||
      'messageUsersShared' ||
      'messageChatShared' ||
      'messagePaidMessagePriceChanged' ||
      'messagePaidMessagesRefunded' ||
      'messageDirectMessagePriceChanged' ||
      'messageChatHasProtectedContentToggled' ||
      'messageChatHasProtectedContentDisableRequested' ||
      'messageBotWriteAccessAllowed' => TelegramServiceMessageKind.chatEvent,
      'messageChatChangeTitle' ||
      'messageChatChangePhoto' ||
      'messageChatDeletePhoto' ||
      'messageChatAddMembers' ||
      'messageChatDeleteMember' ||
      'messagePinMessage' ||
      'messageForumTopicCreated' ||
      'messageForumTopicEdited' => TelegramServiceMessageKind.chatEvent,
      _ => null,
    };
    if (kind == null) return null;
    return TelegramServiceMessage(
      kind: kind,
      isCurrentUser: isCurrentUser,
      text: switch (kind) {
        TelegramServiceMessageKind.joinedByInviteLink => null,
        TelegramServiceMessageKind.joinedByRequest =>
          isCurrentUser
              ? 'You joined the chat request'
              : 'Joined the chat request',
        TelegramServiceMessageKind.screenshotTaken =>
          isCurrentUser ? 'You took a screenshot' : 'A screenshot was taken',
        TelegramServiceMessageKind.contactRegistered =>
          isCurrentUser
              ? 'Your contact joined Telegram'
              : 'Contact joined Telegram',
        TelegramServiceMessageKind.call => _serviceCallText(content, false),
        TelegramServiceMessageKind.groupCall => _serviceCallText(content, true),
        TelegramServiceMessageKind.videoChatScheduled => 'Video chat scheduled',
        TelegramServiceMessageKind.videoChatStarted => 'Video chat started',
        TelegramServiceMessageKind.videoChatEnded => _serviceVideoChatEndedText(
          content,
        ),
        TelegramServiceMessageKind.chatEvent => _serviceChatEventText(content),
      },
    );
  }

  static String _serviceCallText(Map<String, dynamic> content, bool group) {
    final isVideo = content['is_video'] == true;
    final duration = _asInt(content['duration']);
    final label = group
        ? 'Group call'
        : isVideo
        ? 'Video call'
        : 'Call';
    return duration == null || duration <= 0 ? label : '$label · ${duration}s';
  }

  static String _serviceVideoChatEndedText(Map<String, dynamic> content) {
    final duration = _asInt(content['duration']);
    return duration == null || duration <= 0
        ? 'Video chat ended'
        : 'Video chat ended · ${duration}s';
  }

  static String _serviceChatEventText(Map<String, dynamic> content) =>
      switch (content['@type']) {
        'messageChatSetMessageAutoDeleteTimer' ||
        'messageAutoDeleteTimerChanged' => 'Auto-delete timer changed',
        'messageChatSetTheme' => 'Chat theme changed',
        'messageChatSetBackground' => 'Chat background changed',
        'messageChatSetAccentColor' => 'Chat accent color changed',
        'messageChatSetEmojiStatus' => 'Chat emoji status changed',
        'messageChatChangeTitle' => _serviceTitleChangedText(content),
        'messageChatChangePhoto' => 'Chat photo changed',
        'messageChatDeletePhoto' => 'Chat photo removed',
        'messageChatAddMembers' => 'Members added',
        'messageChatDeleteMember' => 'Member removed',
        'messagePinMessage' => 'Message pinned',
        'messageForumTopicCreated' => _serviceForumTopicText(content, false),
        'messageForumTopicEdited' => _serviceForumTopicText(content, true),
        'messageBasicGroupChatCreate' => 'Group created',
        'messageSupergroupChatCreate' => 'Supergroup created',
        'messageChatUpgradeTo' || 'messageChatUpgradeFrom' => 'Chat upgraded',
        'messageForumTopicIsClosedToggled' => 'Forum topic status changed',
        'messageForumTopicIsHiddenToggled' => 'Forum topic visibility changed',
        'messageChecklistTasksAdded' => 'Checklist tasks added',
        'messageChecklistTasksDone' => 'Checklist tasks completed',
        'messageChatOwnerChanged' => 'Chat owner changed',
        'messageChatOwnerLeft' => 'Chat owner left',
        'messageChatBoost' => 'Chat boosted',
        'messageInviteVideoChatParticipants' =>
          'Participants invited to video chat',
        'messageProximityAlertTriggered' => 'Proximity alert triggered',
        'messageUsersShared' => 'Users shared',
        'messageChatShared' => 'Chat shared',
        'messagePaidMessagePriceChanged' => 'Paid message price changed',
        'messagePaidMessagesRefunded' => 'Paid messages refunded',
        'messageDirectMessagePriceChanged' => 'Direct message price changed',
        'messageChatHasProtectedContentToggled' =>
          'Protected content setting changed',
        'messageChatHasProtectedContentDisableRequested' =>
          'Protected content change requested',
        'messageBotWriteAccessAllowed' => 'Bot write access allowed',
        _ => 'Chat settings changed',
      };

  static String _serviceTitleChangedText(Map<String, dynamic> content) {
    final title = _asString(content['title']).trim();
    return title.isEmpty ? 'Chat title changed' : 'Chat title: $title';
  }

  static String _serviceForumTopicText(
    Map<String, dynamic> content,
    bool edited,
  ) {
    final name = _asString(content['name']).trim();
    if (name.isEmpty) {
      return edited ? 'Forum topic edited' : 'Forum topic created';
    }
    return edited ? 'Topic renamed: $name' : 'Topic: $name';
  }

  @override
  Future<String?> resolveServiceMessageText({
    required TelegramServiceMessage service,
    required String locale,
    String? subjectName,
  }) async {
    if (service.text case final text? when text.isNotEmpty) return text;
    final key = service.isCurrentUser ? 'ActionInviteYou' : 'ActionInviteUser';
    final languagePackId = locale.split(RegExp('[-_]')).first;
    final response = await _request({
      '@type': 'getLanguagePackStrings',
      'language_pack_id': languagePackId,
      'keys': [key],
    });
    final values = response['strings'];
    if (values is! List<Object?>) return null;
    for (final item in values) {
      if (item is! Map<String, dynamic> || item['key'] != key) continue;
      final value = item['value'];
      if (value is! Map<String, dynamic>) return null;
      final text = _nonEmptyString(value['value']);
      if (text == null) return null;
      return service.isCurrentUser
          ? text
          : _replaceTelegramPlaceholder(text, subjectName);
    }
    return null;
  }

  static String _replaceTelegramPlaceholder(String value, String? subject) {
    final name = subject ?? '';
    return value
        .replaceAll('%1\$s', name)
        .replaceAll('%@', name)
        .replaceAll('un1', name);
  }

  static TelegramStickerSet _mapStickerSet(Map<String, dynamic> raw) {
    final value = raw['sticker_set'];
    final set = value is Map<String, dynamic> ? value : raw;
    final values = set['stickers'];
    final stickers = values is List<Object?>
        ? values
              .whereType<Map<String, dynamic>>()
              .map(_mapSticker)
              .toList(growable: false)
        : const <TelegramSticker>[];
    return TelegramStickerSet(
      id: _asInt(set['id']) ?? 0,
      title: _asString(set['title']),
      shortName: _asString(set['short_name']),
      stickers: stickers,
      isInstalled: set['is_installed'] == true,
    );
  }

  static TelegramSticker _mapSticker(
    Map<String, dynamic> raw, {
    bool isCustomEmoji = false,
  }) {
    final file = raw['sticker'];
    final fileMap = file is Map<String, dynamic> ? file : null;
    final local = fileMap?['local'];
    final localMap = local is Map<String, dynamic> ? local : null;
    final localPath = localMap?['is_downloading_completed'] == true
        ? _nonEmptyString(localMap?['path'])
        : null;
    return TelegramSticker(
      id: _asInt(raw['id']) ?? 0,
      setId: _asInt(raw['set_id']) ?? 0,
      emoji: _asString(raw['emoji']),
      width: _asInt(raw['width']) ?? 0,
      height: _asInt(raw['height']) ?? 0,
      fileId: _asInt(fileMap?['id']) ?? 0,
      localPath: localPath,
      isAnimated: raw['is_animated'] == true,
      isVideo: raw['is_video'] == true,
      isCustomEmoji: isCustomEmoji,
    );
  }

  static ({
    String text,
    List<TelegramTextEntity> entities,
    TelegramMediaAttachment? media,
    TelegramPoll? poll,
  })
  _mapNamedMedia(
    Map<String, dynamic> content, {
    required String field,
    required String fileField,
    required TelegramMediaKind kind,
  }) {
    final value = content[field];
    final details = value is Map<String, dynamic> ? value : null;
    final fileValue = details?[fileField];
    final file = fileValue is Map<String, dynamic> ? fileValue : null;
    final caption = _mapFormattedText(content['caption']);
    return (
      text: caption.text,
      entities: caption.entities,
      media: _mapFileMedia(kind, file, details),
      poll: null,
    );
  }

  static TelegramMediaAttachment _mapPhoto(Object? value) {
    final photo = value is Map<String, dynamic> ? value : null;
    final sizes = photo?['sizes'];
    Map<String, dynamic>? largestFile;
    Map<String, dynamic>? smallestFile;
    var largestSize = -1;
    var smallestSize = 0x7fffffff;
    if (sizes is List<Object?>) {
      for (final value in sizes) {
        if (value is! Map<String, dynamic>) continue;
        final fileValue = value['photo'];
        if (fileValue is! Map<String, dynamic>) continue;
        final size = _asInt(fileValue['size']) ?? 0;
        if (size > largestSize) {
          largestSize = size;
          largestFile = fileValue;
        }
        if (size > 0 && size < smallestSize) {
          smallestSize = size;
          smallestFile = fileValue;
        }
      }
    }
    final main = _mapFileMedia(TelegramMediaKind.photo, largestFile, null);
    final thumbnailLocal = smallestFile?['local'];
    final local = thumbnailLocal is Map<String, dynamic>
        ? thumbnailLocal
        : null;
    return TelegramMediaAttachment(
      kind: main.kind,
      fileId: main.fileId,
      fileName: main.fileName,
      mimeType: main.mimeType,
      fileSize: main.fileSize,
      durationSeconds: main.durationSeconds,
      width: main.width,
      height: main.height,
      localPath: main.localPath,
      thumbnailFileId: _asInt(smallestFile?['id']),
      thumbnailLocalPath: local?['is_downloading_completed'] == true
          ? _nonEmptyString(local?['path'])
          : null,
      isDownloading: main.isDownloading,
      downloadProgressPercent: main.downloadProgressPercent,
      isUploading: main.isUploading,
      uploadProgressPercent: main.uploadProgressPercent,
    );
  }

  static TelegramMediaAttachment _mapFileMedia(
    TelegramMediaKind kind,
    Map<String, dynamic>? file,
    Map<String, dynamic>? details,
  ) {
    final local = file?['local'];
    final localFile = local is Map<String, dynamic> ? local : null;
    final thumbnailValue = details?['thumbnail'];
    final thumbnail = thumbnailValue is Map<String, dynamic>
        ? thumbnailValue
        : null;
    final thumbnailFileValue = thumbnail?['file'];
    final thumbnailFile = thumbnailFileValue is Map<String, dynamic>
        ? thumbnailFileValue
        : null;
    final thumbnailLocalValue = thumbnailFile?['local'];
    final thumbnailLocal = thumbnailLocalValue is Map<String, dynamic>
        ? thumbnailLocalValue
        : null;
    final path = localFile?['is_downloading_completed'] == true
        ? _asString(localFile?['path'])
        : '';
    final thumbnailPath = thumbnailLocal?['is_downloading_completed'] == true
        ? _asString(thumbnailLocal?['path'])
        : '';
    return TelegramMediaAttachment(
      kind: kind,
      fileId: _asInt(file?['id']),
      fileName: _nonEmptyString(details?['file_name']),
      mimeType: _nonEmptyString(details?['mime_type']),
      fileSize: _asInt(file?['size']),
      durationSeconds: _asInt(details?['duration']),
      width: _asInt(details?['width']),
      height: _asInt(details?['height']),
      localPath: path.isEmpty ? null : path,
      thumbnailFileId: _asInt(thumbnailFile?['id']),
      thumbnailLocalPath: thumbnailPath.isEmpty ? null : thumbnailPath,
      isDownloading: localFile?['is_downloading_active'] == true,
      downloadProgressPercent: _progressPercent(
        _asInt(file?['size']) ?? _asInt(file?['expected_size']) ?? 0,
        _asInt(localFile?['downloaded_size']) ?? 0,
      ),
      isUploading:
          file?['remote'] is Map<String, dynamic> &&
          (file?['remote'] as Map<String, dynamic>)['is_uploading_active'] ==
              true,
      uploadProgressPercent: _progressPercent(
        _asInt(file?['size']) ?? _asInt(file?['expected_size']) ?? 0,
        file?['remote'] is Map<String, dynamic>
            ? _asInt(
                    (file?['remote'] as Map<String, dynamic>)['uploaded_size'],
                  ) ??
                  0
            : 0,
      ),
    );
  }

  static int? _progressPercent(int total, int current) =>
      total <= 0 ? null : (current * 100 / total).round().clamp(0, 100);

  static Map<String, dynamic> _callProtocolJson(
    TelegramCallProtocol protocol,
  ) => {
    '@type': 'callProtocol',
    'udp_p2p': protocol.udpP2p,
    'udp_reflector': protocol.udpReflector,
    'min_layer': protocol.minLayer,
    'max_layer': protocol.maxLayer,
    'library_versions': protocol.libraryVersions,
  };

  static TelegramCall? _mapCall(Map<String, dynamic> raw) {
    final id = _asInt(raw['id']);
    final uniqueId = _asInt(raw['unique_id']);
    final userId = _asInt(raw['user_id']);
    final state = raw['state'];
    if (id == null ||
        uniqueId == null ||
        userId == null ||
        state is! Map<String, dynamic>) {
      return null;
    }

    final stateName = _asString(state['@type']);
    final protocol = stateName == 'callStateReady'
        ? _mapCallProtocol(state['protocol'])
        : null;
    final servers = stateName == 'callStateReady'
        ? _mapCallServers(state['servers'])
        : const <TelegramCallServer>[];
    return TelegramCall(
      id: id,
      uniqueId: uniqueId,
      userId: userId,
      isOutgoing: raw['is_outgoing'] == true,
      isVideo: raw['is_video'] == true,
      state: _mapCallState(stateName),
      protocol: protocol,
      servers: servers,
      encryptionKey: stateName == 'callStateReady'
          ? _decodeBytes(state['encryption_key'])
          : const [],
      emojis: stateName == 'callStateReady'
          ? _stringList(state['emojis'])
          : const [],
      allowP2p: stateName == 'callStateReady' && state['allow_p2p'] == true,
      isGroupCallSupported:
          stateName == 'callStateReady' &&
          state['is_group_call_supported'] == true,
      customParameters: stateName == 'callStateReady'
          ? _nonEmptyString(state['custom_parameters'])
          : null,
    );
  }

  static TelegramCallState _mapCallState(String value) => switch (value) {
    'callStateEmpty' => TelegramCallState.empty,
    'callStatePending' => TelegramCallState.pending,
    'callStateExchangingKeys' => TelegramCallState.exchangingKey,
    'callStateReady' => TelegramCallState.ready,
    'callStateHangingUp' => TelegramCallState.hangingUp,
    'callStateDiscarded' => TelegramCallState.discarded,
    'callStateError' => TelegramCallState.error,
    _ => TelegramCallState.unknown,
  };

  static TelegramCallProtocol? _mapCallProtocol(Object? value) {
    if (value is! Map<String, dynamic> || value['@type'] != 'callProtocol') {
      return null;
    }
    return TelegramCallProtocol(
      udpP2p: value['udp_p2p'] == true,
      udpReflector: value['udp_reflector'] == true,
      minLayer: _asInt(value['min_layer']) ?? 0,
      maxLayer: _asInt(value['max_layer']) ?? 0,
      libraryVersions: _stringList(value['library_versions']),
    );
  }

  static List<TelegramCallServer> _mapCallServers(Object? value) {
    if (value is! List<Object?>) return const [];
    return List.unmodifiable(
      value.whereType<Map<String, dynamic>>().map((raw) {
        final type = raw['type'];
        final typeName = type is Map<String, dynamic>
            ? _asString(type['@type'])
            : '';
        return TelegramCallServer(
          id: _asInt(raw['id']) ?? 0,
          ipAddress: _asString(raw['ip_address']),
          ipv6Address: _asString(raw['ipv6_address']),
          port: _asInt(raw['port']) ?? 0,
          kind: switch (typeName) {
            'callServerTypeTelegramReflector' =>
              TelegramCallServerKind.telegramReflector,
            'callServerTypeWebrtc' => TelegramCallServerKind.webrtc,
            _ => TelegramCallServerKind.unknown,
          },
          peerTag:
              typeName == 'callServerTypeTelegramReflector' &&
                  type is Map<String, dynamic>
              ? _decodeBytes(type['peer_tag'])
              : null,
          isTcp:
              typeName == 'callServerTypeTelegramReflector' &&
              type is Map<String, dynamic> &&
              type['is_tcp'] == true,
          username:
              typeName == 'callServerTypeWebrtc' && type is Map<String, dynamic>
              ? _nonEmptyString(type['username'])
              : null,
          password:
              typeName == 'callServerTypeWebrtc' && type is Map<String, dynamic>
              ? _nonEmptyString(type['password'])
              : null,
          supportsTurn:
              typeName == 'callServerTypeWebrtc' &&
              type is Map<String, dynamic> &&
              type['supports_turn'] == true,
          supportsStun:
              typeName == 'callServerTypeWebrtc' &&
              type is Map<String, dynamic> &&
              type['supports_stun'] == true,
        );
      }),
    );
  }

  static List<String> _stringList(Object? value) => value is List<Object?>
      ? List.unmodifiable(value.whereType<String>())
      : const [];

  static List<int> _decodeBytes(Object? value) {
    final encoded = _nonEmptyString(value);
    if (encoded == null) return const [];
    try {
      return List.unmodifiable(base64Decode(encoded));
    } on FormatException {
      return const [];
    }
  }

  static ({String text, List<TelegramTextEntity> entities}) _mapFormattedText(
    Object? value,
  ) {
    if (value is! Map<String, dynamic>) {
      return (text: '', entities: const []);
    }
    final text = _asString(value['text']);
    final rawEntities = value['entities'];
    if (text.isEmpty || rawEntities is! List<Object?>) {
      return (text: text, entities: const []);
    }
    final entities = <TelegramTextEntity>[];
    for (final raw in rawEntities) {
      if (raw is! Map<String, dynamic>) continue;
      final type = raw['type'];
      if (type is! Map<String, dynamic>) continue;
      final typeName = _asString(type['@type']);
      final offset = _asInt(raw['offset']);
      final length = _asInt(raw['length']);
      if (typeName.isEmpty ||
          offset == null ||
          length == null ||
          offset < 0 ||
          length <= 0 ||
          offset + length > text.length ||
          !_isUtf16Boundary(text, offset) ||
          !_isUtf16Boundary(text, offset + length)) {
        continue;
      }
      final kind = switch (typeName) {
        'textEntityTypeBold' => TelegramTextEntityKind.bold,
        'textEntityTypeItalic' => TelegramTextEntityKind.italic,
        'textEntityTypeUnderline' => TelegramTextEntityKind.underline,
        'textEntityTypeStrikethrough' => TelegramTextEntityKind.strikethrough,
        'textEntityTypeSpoiler' => TelegramTextEntityKind.spoiler,
        'textEntityTypeCode' => TelegramTextEntityKind.code,
        'textEntityTypePre' => TelegramTextEntityKind.pre,
        'textEntityTypeUrl' => TelegramTextEntityKind.url,
        'textEntityTypeTextUrl' => TelegramTextEntityKind.textUrl,
        'textEntityTypeEmailAddress' => TelegramTextEntityKind.email,
        'textEntityTypePhoneNumber' => TelegramTextEntityKind.phoneNumber,
        'textEntityTypeMention' => TelegramTextEntityKind.mention,
        'textEntityTypeMentionName' => TelegramTextEntityKind.mentionName,
        'textEntityTypeHashtag' => TelegramTextEntityKind.hashtag,
        'textEntityTypeCashtag' => TelegramTextEntityKind.cashtag,
        'textEntityTypeBotCommand' => TelegramTextEntityKind.botCommand,
        'textEntityTypeBankCardNumber' => TelegramTextEntityKind.bankCard,
        'textEntityTypeCustomEmoji' => TelegramTextEntityKind.customEmoji,
        _ => TelegramTextEntityKind.unknown,
      };
      final argument = switch (kind) {
        TelegramTextEntityKind.textUrl => _nonEmptyString(type['url']),
        TelegramTextEntityKind.mentionName => _asInt(
          type['user_id'],
        )?.toString(),
        TelegramTextEntityKind.pre => _nonEmptyString(type['language']),
        TelegramTextEntityKind.customEmoji => _asInt(
          type['custom_emoji_id'],
        )?.toString(),
        _ => null,
      };
      entities.add(
        TelegramTextEntity(
          offset: offset,
          length: length,
          kind: kind,
          typeName: typeName,
          argument: argument,
        ),
      );
    }
    return (text: text, entities: List.unmodifiable(entities));
  }

  static bool _isUtf16Boundary(String text, int offset) {
    if (offset == 0 || offset == text.length) return true;
    final previous = text.codeUnitAt(offset - 1);
    final current = text.codeUnitAt(offset);
    final splitsSurrogatePair =
        previous >= 0xd800 &&
        previous <= 0xdbff &&
        current >= 0xdc00 &&
        current <= 0xdfff;
    return !splitsSurrogatePair;
  }

  static String? _nonEmptyString(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return value;
  }

  static TelegramChatKind? _mapChatKind(Map<String, dynamic> type) =>
      switch (type['@type']) {
        'chatTypePrivate' => TelegramChatKind.privateChat,
        'chatTypeSecret' => TelegramChatKind.secretChat,
        'chatTypeBasicGroup' => TelegramChatKind.basicGroup,
        'chatTypeSupergroup' =>
          type['is_channel'] == true
              ? TelegramChatKind.channel
              : TelegramChatKind.supergroup,
        _ => null,
      };

  static String? _userUsername(Map<String, dynamic> user) {
    final usernames = user['usernames'];
    if (usernames is Map<String, dynamic>) {
      final active = usernames['active_usernames'];
      if (active is List<Object?> && active.isNotEmpty) {
        final username = _nonEmptyString(active.first);
        if (username != null) return username;
      }
    }
    return _nonEmptyString(user['username']);
  }

  static TelegramChatMemberRole _chatMemberRole(Map<String, dynamic> status) =>
      switch (status['@type']) {
        'chatMemberStatusCreator' => TelegramChatMemberRole.owner,
        'chatMemberStatusAdministrator' => TelegramChatMemberRole.administrator,
        'chatMemberStatusMember' => TelegramChatMemberRole.member,
        'chatMemberStatusRestricted' => TelegramChatMemberRole.restricted,
        'chatMemberStatusLeft' => TelegramChatMemberRole.left,
        'chatMemberStatusBanned' => TelegramChatMemberRole.banned,
        _ => TelegramChatMemberRole.unknown,
      };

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

  static bool _messageCanRetry(Map<String, dynamic>? message) {
    final state = message?['sending_state'];
    return state is Map<String, dynamic> &&
        state['@type'] == 'messageSendingStateFailed' &&
        state['can_retry'] == true;
  }

  @override
  Future<TelegramChatDraft?> loadChatDraft({
    required ChatId chatId,
    int? messageThreadId,
  }) async {
    final chat = await _request({'@type': 'getChat', 'chat_id': chatId.value});
    final text = _mapDraftText(chat['draft_message']) ?? '';
    return text.isEmpty ? null : TelegramChatDraft(text: text);
  }

  @override
  Future<void> saveChatDraft({
    required ChatId chatId,
    required String text,
    int? messageThreadId,
  }) async {
    final normalized = text.trim().isEmpty ? '' : text;
    await _request({
      '@type': 'setChatDraftMessage',
      'chat_id': chatId.value,
      'topic_id': messageThreadId == null
          ? null
          : {'@type': 'messageTopicForum', 'forum_topic_id': messageThreadId},
      'draft_message': normalized.isEmpty
          ? null
          : {
              '@type': 'draftMessage',
              'reply_to': null,
              'date': DateTime.now().millisecondsSinceEpoch ~/ 1000,
              'input_message_text': {
                '@type': 'inputMessageText',
                'text': {
                  '@type': 'formattedText',
                  'text': normalized,
                  'entities': <Object?>[],
                },
                'link_preview_options': null,
                'clear_draft': false,
              },
            },
    });
  }

  static int? _positiveInt(Object? value) {
    final parsed = _asInt(value);
    return parsed != null && parsed > 0 ? parsed : null;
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

  static double? _asDouble(Object? value) => switch (value) {
    double number => number,
    num number => number.toDouble(),
    String text => double.tryParse(text),
    _ => null,
  };

  static String _asString(Object? value) => value is String ? value : '';

  static String? _mapDraftText(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final inputText = value['input_message_text'];
    if (inputText is! Map<String, dynamic>) return null;
    final formatted = inputText['text'];
    if (formatted is! Map<String, dynamic>) return null;
    return _asString(formatted['text']);
  }

  static String _safeDiagnosticMessage(String message) {
    final normalized = message.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
    if (normalized.contains('/') ||
        normalized.contains(String.fromCharCode(92)) ||
        normalized.contains('@')) {
      return 'details omitted';
    }
    if (normalized.length > 160) {
      return '${normalized.substring(0, 160)}…';
    }
    return normalized.isEmpty ? 'not provided by TDLib' : normalized;
  }

  static String? _authorizationDiagnosticCode(TdLibRequestException error) {
    if (error.requestType == 'setTdlibParameters' &&
        error.code == 401 &&
        error.message == 'Wrong database encryption key') {
      return 'database_key_mismatch';
    }
    return null;
  }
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
