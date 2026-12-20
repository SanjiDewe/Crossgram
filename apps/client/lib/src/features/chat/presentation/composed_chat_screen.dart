import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations_context.dart';
import '../../../app/sanovabase_composition_root.dart';
import '../../../telegram/application/telegram_message_actions_port.dart';
import '../../../telegram/application/telegram_bulk_message_actions_port.dart';
import '../../../telegram/application/telegram_bot_port.dart';
import '../../../telegram/application/telegram_chat_activity_port.dart';
import '../../../telegram/application/telegram_chat_media_search_port.dart';
import '../../../telegram/application/telegram_message_retry_port.dart';
import '../../../telegram/application/telegram_message_capabilities_port.dart';
import '../../../telegram/application/telegram_message_reactions_port.dart';
import '../../../telegram/application/telegram_poll_port.dart';
import '../../../telegram/application/telegram_forum_topic_port.dart';
import '../../../telegram/application/telegram_payment_port.dart';
import '../../../telegram/application/telegram_chat_send_capabilities_port.dart';
import '../../../telegram/application/telegram_chat_footer_state.dart';
import '../../../telegram/application/telegram_chat_content_port.dart';
import '../../../telegram/application/telegram_chat_draft_port.dart';
import '../../../telegram/application/telegram_scheduled_message_port.dart';
import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/application/telegram_sticker_port.dart';
import '../../../telegram/application/telegram_user_presence_port.dart';
import '../../../telegram/application/telegram_peer_profile_port.dart';
import '../../../telegram/application/telegram_chat_member_port.dart';
import '../../../telegram/application/telegram_chat_invite_port.dart';
import '../../../telegram/application/telegram_service_message_text_port.dart';
import '../../../telegram/application/telegram_send_reconciliation.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../../../telegram/domain/telegram_sticker_models.dart';
import '../../../telegram/infrastructure/telegram_calls_coordinator.dart';
import '../../../telegram/application/telegram_call_availability_port.dart';
import '../../translation/application/outgoing_translation_controller.dart';
import '../../translation/domain/translation_language_catalog.dart';
import '../../translation/presentation/preferences_screen.dart';
import '../../payment/presentation/payment_purchase_screen.dart';
import '../../voice_translation/application/voice_translation_controller.dart';
import '../infrastructure/transient_telegram_voice_note_recorder.dart';
import '../application/chat_message_reducer.dart';
import '../application/forum_topic_message_projection.dart';
import 'telegram_chat_background.dart';
import '../application/telegram_runtime_controller.dart';
import '../domain/chat_id.dart';
import 'chat_list_screen.dart';
import 'chat_screen.dart';
import 'camera_media_capture_dialog.dart';
import 'telegram_peer_profile_screen.dart';
import 'telegram_web_app_screen.dart';
import 'telegram_native_features_screen.dart';
import 'telegram_sticker_picker_dialog.dart';

class ComposedChatScreen extends StatefulWidget {
  const ComposedChatScreen({
    super.key,
    required this.initialThread,
    required this.composition,
    required this.runtime,
  });

  final ChatThreadPresentation initialThread;
  final SanovabaseCompositionRoot composition;
  final TelegramRuntimeController runtime;

  @override
  State<ComposedChatScreen> createState() => _ComposedChatScreenState();
}

final class _TelegramContactPickerDialog extends StatefulWidget {
  const _TelegramContactPickerDialog({required this.contacts});

  final List<TelegramChatSummary> contacts;

  @override
  State<_TelegramContactPickerDialog> createState() =>
      _TelegramContactPickerDialogState();
}

final class _TelegramContactPickerDialogState
    extends State<_TelegramContactPickerDialog> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TelegramContactDraft _draftFor(TelegramChatSummary contact) {
    final parts = contact.title.trim().split(RegExp(r'\s+'));
    return TelegramContactDraft(
      firstName: parts.first,
      lastName: parts.length > 1 ? parts.skip(1).join(' ') : '',
      phoneNumber: '',
      userId: contact.peerUserId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Share Contact'),
      content: SizedBox(
        width: 320,
        height: 360,
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, _) {
            final query = value.text.trim().toLowerCase();
            final contacts = widget.contacts
                .where(
                  (contact) =>
                      query.isEmpty ||
                      contact.title.toLowerCase().contains(query),
                )
                .toList(growable: false);
            return Column(
              children: [
                TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: contacts.isEmpty
                      ? const Center(child: Text('No contacts available'))
                      : ListView.builder(
                          itemCount: contacts.length,
                          itemBuilder: (context, index) {
                            final contact = contacts[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundImage: contact.avatarLocalPath == null
                                    ? null
                                    : FileImage(File(contact.avatarLocalPath!)),
                                child: contact.avatarLocalPath == null
                                    ? Text(
                                        contact.title.isEmpty
                                            ? '?'
                                            : contact.title[0].toUpperCase(),
                                      )
                                    : null,
                              ),
                              title: Text(contact.title),
                              onTap: () =>
                                  Navigator.pop(context, _draftFor(contact)),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

/// Location picker following Unigram's device-location and map-picker flow.
final class _CrossgramLocationDialog extends StatefulWidget {
  const _CrossgramLocationDialog({
    required this.latitude,
    required this.longitude,
    required this.livePeriod,
  });

  final TextEditingController latitude;
  final TextEditingController longitude;
  final TextEditingController livePeriod;

  @override
  State<_CrossgramLocationDialog> createState() =>
      _CrossgramLocationDialogState();
}

final class _CrossgramLocationDialogState
    extends State<_CrossgramLocationDialog> {
  final _mapController = MapController();
  LatLng? _currentLocation;
  LatLng? _selectedLocation;
  double? _accuracy;
  String? _locationError;
  bool _mapInteractive = false;
  bool _loadingLocation = true;
  bool _mapReady = false;

  void _safeSetState(VoidCallback update) {
    if (!mounted) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      setState(update);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(update);
    });
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadCurrentLocation());
  }

  Future<void> _loadCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const _LocationUnavailable('Location services are disabled.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const _LocationUnavailable(
          'Location permission was not granted.',
        );
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final location = LatLng(position.latitude, position.longitude);
      _safeSetState(() {
        _currentLocation = location;
        _selectedLocation = location;
        _accuracy = position.accuracy;
        _loadingLocation = false;
      });
      _moveMap(location);
    } on _LocationUnavailable catch (error) {
      if (!mounted) return;
      _safeSetState(() {
        _locationError = error.message;
        _loadingLocation = false;
      });
    } catch (_) {
      if (!mounted) return;
      _safeSetState(() {
        _locationError = 'Unable to determine the current location.';
        _loadingLocation = false;
      });
    }
  }

  TelegramLocationDraft? get _draft {
    final location = _selectedLocation;
    final period = int.tryParse(widget.livePeriod.text.trim());
    if (location == null || period == null || period < 0) return null;
    return TelegramLocationDraft(
      latitude: location.latitude,
      longitude: location.longitude,
      horizontalAccuracy: _accuracy,
      livePeriod: period,
    );
  }

  void _updateSelectedLocation(MapCamera camera) {
    if (_selectedLocation == camera.center) return;
    _safeSetState(() => _selectedLocation = camera.center);
  }

  void _moveMap(LatLng location) {
    if (_mapReady) {
      _mapController.move(location, 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Location',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 152,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      IgnorePointer(
                        ignoring: !_mapInteractive,
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter:
                                _selectedLocation ?? const LatLng(0, 0),
                            initialZoom: _selectedLocation == null ? 2 : 15,
                            onMapReady: () {
                              _mapReady = true;
                              if (_selectedLocation case final location?) {
                                _moveMap(location);
                              }
                            },
                            interactionOptions: InteractionOptions(
                              flags: _mapInteractive
                                  ? InteractiveFlag.all
                                  : InteractiveFlag.none,
                            ),
                            onPositionChanged: (camera, _) =>
                                _updateSelectedLocation(camera),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.crossgram.client',
                            ),
                            ExpandableAttributionLayer(
                              adjacentPersistentChild: const Text(
                                '© OpenStreetMap contributors',
                                style: TextStyle(fontSize: 9),
                              ),
                              expandedBuilder: (context) => const Text(
                                '© OpenStreetMap contributors',
                                style: TextStyle(fontSize: 9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IgnorePointer(
                        child: Icon(
                          Icons.location_on,
                          size: 48,
                          color: colors.primary,
                        ),
                      ),
                      if (_loadingLocation)
                        const Positioned(
                          top: 8,
                          right: 8,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      Positioned(
                        bottom: 12,
                        child: FilledButton(
                          onPressed: () =>
                              setState(() => _mapInteractive = true),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            minimumSize: const Size(0, 36),
                          ),
                          child: const Text('Set Location on Map'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _currentLocation == null
                    ? _loadCurrentLocation
                    : () {
                        _safeSetState(
                          () => _selectedLocation = _currentLocation,
                        );
                        _moveMap(_currentLocation!);
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            Icons.my_location,
                            size: 38,
                            color: colors.primary,
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check,
                                size: 14,
                                color: colors.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Send My Current Location'),
                            Text(
                              _locationError ??
                                  (_accuracy == null
                                      ? 'Finding your location…'
                                      : 'Accurate to ${_accuracy!.toStringAsFixed(0)} meters'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _draft == null
                        ? null
                        : () => Navigator.pop(context, _draft),
                    child: const Text('Send'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _LocationUnavailable implements Exception {
  const _LocationUnavailable(this.message);

  final String message;
}

final class _ComposedChatScreenState extends State<ComposedChatScreen> {
  late final ChatId _chatId = widget.initialThread.summary.chatId;
  late final OutgoingTranslationController _outgoing = widget.composition
      .outgoingFor(_chatId);
  late final VoiceTranslationController _voice = widget.composition.voiceFor(
    _chatId,
    allowVoiceTranslation: !_isSecretChat,
  );
  bool _operationInProgress = false;
  bool _voiceTranslationRecording = false;
  Future<void>? _voiceTranslationStart;
  Future<void> Function()? _cancelOperation;
  TelegramChatSendCapabilities? _sendCapabilities;
  late final TelegramPaymentPort? _payments =
      widget.composition.telegramClient is TelegramPaymentPort
      ? widget.composition.telegramClient as TelegramPaymentPort
      : null;
  late final TelegramForumTopicPort? _forumTopics =
      widget.composition.telegramClient is TelegramForumTopicPort
      ? widget.composition.telegramClient as TelegramForumTopicPort
      : null;
  late final TelegramScheduledMessagePort? _scheduledMessages =
      widget.composition.telegramClient is TelegramScheduledMessagePort
      ? widget.composition.telegramClient as TelegramScheduledMessagePort
      : null;
  TelegramUserPresence? _presence;
  int? _presenceUserId;
  StreamSubscription<TelegramUpdate>? _permissionsSubscription;
  StreamSubscription<TelegramCallRuntimeEvent>? _callsSubscription;
  TelegramCall? _call;
  Timer? _typingActivityTimer;
  Timer? _draftUpdateGuardTimer;
  Timer? _draftSaveTimer;
  bool _typingActivityActive = false;
  bool _draftEditedLocally = false;
  bool _draftSavePending = false;
  String _pendingDraftText = '';
  String _initialDraft = '';
  final ChatMessageReducer _forumTopicReducer = ChatMessageReducer();
  int? _activeForumTopicId;
  String? _activeForumTopicName;
  bool _showingScheduledMessages = false;
  List<LocalMessageState> _scheduledVisibleMessages = const [];
  TelegramSticker? _greetingSticker;

  void _safeSetState(VoidCallback update) {
    if (!mounted) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      setState(update);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(update);
    });
  }

  @override
  void initState() {
    super.initState();
    unawaited(widget.runtime.loadChatHistory(_chatId));
    _permissionsSubscription = widget.composition.telegramClient.updates.listen(
      (update) {
        if (update is TelegramUserPresenceUpdate &&
            update.userId == _presenceUserId) {
          _safeSetState(() => _presence = update.presence);
        }
        if (update is TelegramChatPermissionsChangedUpdate &&
            update.chatId == _chatId) {
          unawaited(_loadSendCapabilities());
        }
        if (update is TelegramChatSummaryUpdate &&
            update.summary.chatId == _chatId) {
          unawaited(_loadSendCapabilities());
        }
        if (update is TelegramChatDraftUpdate &&
            update.chatId == _chatId &&
            _activeForumTopicId == null &&
            !_draftEditedLocally &&
            mounted) {
          _safeSetState(() {
            _initialDraft = update.text;
            _pendingDraftText = update.text;
            _draftSavePending = false;
          });
        }
        if (update is TelegramGreetingStickerUpdate &&
            widget.initialThread.summary.kind == TelegramChatKind.privateChat) {
          _safeSetState(() => _greetingSticker = update.sticker);
        }
        if (update is TelegramConnectionUpdate &&
            update.state == TelegramConnectionState.ready) {
          unawaited(_loadSendCapabilities());
        }
      },
    );
    _callsSubscription = widget.composition.calls.events.listen((event) {
      final peerUserId = widget.initialThread.summary.peerUserId;
      if (peerUserId == null || event.call?.userId != peerUserId) return;
      if (!mounted) return;
      _safeSetState(() => _call = event.call);
    });
    unawaited(
      _loadUserPresence(
        widget.initialThread.summary.isSavedMessages
            ? null
            : widget.initialThread.summary.peerUserId,
      ),
    );
    unawaited(_loadSendCapabilities());
    unawaited(_loadDraft());
    unawaited(_loadGreetingSticker());
  }

  @override
  void dispose() {
    _typingActivityTimer?.cancel();
    _draftUpdateGuardTimer?.cancel();
    _draftSaveTimer?.cancel();
    if (_draftSavePending) {
      unawaited(_saveDraft(_pendingDraftText));
    }
    if (_typingActivityActive) {
      final activity = _chatActivity;
      if (activity != null) {
        unawaited(activity.sendChatActivity(chatId: _chatId, activity: null));
      }
    }
    unawaited(_permissionsSubscription?.cancel());
    unawaited(_callsSubscription?.cancel());
    super.dispose();
  }

  TelegramChatActivityPort? get _chatActivity =>
      widget.composition.telegramClient is TelegramChatActivityPort
      ? widget.composition.telegramClient as TelegramChatActivityPort
      : null;

  Future<void> _setChatActivity(TelegramChatActivityKind? activity) async {
    final port = _chatActivity;
    if (port == null) return;
    try {
      await port.sendChatActivity(chatId: _chatId, activity: activity);
    } on Object {
      // Activity indicators are best-effort and must never block sending.
    }
  }

  void _onDraftChanged(String text) {
    _pendingDraftText = text;
    _draftSavePending = true;
    _draftEditedLocally = true;
    _draftUpdateGuardTimer?.cancel();
    _draftUpdateGuardTimer = Timer(const Duration(milliseconds: 500), () {
      _draftEditedLocally = false;
    });
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 300), () async {
      await _saveDraft(_pendingDraftText);
      _draftSavePending = false;
    });
    final activity = _chatActivity;
    if (activity == null) return;
    _typingActivityTimer?.cancel();
    if (text.trim().isEmpty) {
      if (_typingActivityActive) {
        _typingActivityActive = false;
        unawaited(activity.sendChatActivity(chatId: _chatId, activity: null));
      }
      return;
    }
    if (!_typingActivityActive) {
      _typingActivityActive = true;
      unawaited(
        activity.sendChatActivity(
          chatId: _chatId,
          activity: TelegramChatActivityKind.typing,
        ),
      );
    }
    _typingActivityTimer = Timer(const Duration(seconds: 5), () {
      _typingActivityActive = false;
      unawaited(activity.sendChatActivity(chatId: _chatId, activity: null));
    });
  }

  Future<void> _loadSendCapabilities() async {
    final port = _chatSendCapabilities;
    if (port == null) return;
    try {
      final capabilities = await port.getChatSendCapabilities(_chatId);
      if (mounted) {
        _safeSetState(() => _sendCapabilities = capabilities);
        if (!capabilities.canSendText && _typingActivityActive) {
          _typingActivityTimer?.cancel();
          _typingActivityActive = false;
          unawaited(_setChatActivity(null));
        }
      }
    } on Object {
      if (mounted &&
          widget.initialThread.summary.kind != TelegramChatKind.privateChat) {
        _safeSetState(() => _sendCapabilities = null);
      }
    }
  }

  Future<void> _loadGreetingSticker() async {
    if (widget.initialThread.summary.kind != TelegramChatKind.privateChat) {
      return;
    }
    final port = _stickerPort;
    if (port == null) return;
    try {
      final sticker = await port.loadGreetingSticker();
      if (mounted && sticker != null && _greetingSticker == null) {
        _safeSetState(() => _greetingSticker = sticker);
      }
    } on Object {
      // Greeting artwork is optional and must not block opening a chat.
    }
  }

  Future<void> _sendGreetingSticker() async {
    final port = _stickerPort;
    final sticker = _greetingSticker;
    if (port == null || sticker == null || _operationInProgress) return;
    await _runOperation(() async {
      await port.sendSticker(
        chatId: _chatId,
        sticker: sticker,
        idempotencyKey:
            'greeting:${_chatId.value}:${sticker.fileId}:${DateTime.now().microsecondsSinceEpoch}',
      );
    });
  }

  Future<void> _loadUserPresence(int? userId) async {
    _presenceUserId = userId;
    _presence = null;
    if (userId == null) return;
    final port = widget.composition.telegramClient;
    final TelegramUserPresencePort? presencePort =
        port is TelegramUserPresencePort
        ? port as TelegramUserPresencePort
        : null;
    if (presencePort == null) return;
    try {
      final presence = await presencePort.getUserPresence(userId);
      if (mounted && _presenceUserId == userId) {
        _safeSetState(() => _presence = presence);
      }
    } on Object {
      // Telegram privacy settings can hide presence; omit it in that case.
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.runtime,
    builder: (context, _) {
      final state = widget.runtime.presentationState;
      final thread = _findThread(state) ?? widget.initialThread;
      final isSecretChat = thread.summary.kind == TelegramChatKind.secretChat;
      final sendCapabilities = _sendCapabilities;
      final requiresSendCapabilities =
          thread.summary.kind != TelegramChatKind.privateChat;
      final footerState =
          !requiresSendCapabilities ||
              sendCapabilities != null &&
                  (sendCapabilities.canSendText ||
                      sendCapabilities.canSendAnyMedia ||
                      sendCapabilities.canSendVoiceNote)
          ? TelegramChatFooterState.composer
          : sendCapabilities == null
          ? TelegramChatFooterState.loading
          : TelegramChatFooterState.restricted;
      final l10n = appLocalizationsOf(context);
      final topicMessages = projectForumTopicMessages(
        chatId: _chatId,
        topicId: _activeForumTopicId,
        topicMessages: _forumTopicReducer.messages,
        threadMessages: thread.messages,
      );
      final visibleMessages = _showingScheduledMessages
          ? _scheduledVisibleMessages
          : _activeForumTopicId == null
          ? thread.messages
          : List<LocalMessageState>.unmodifiable(topicMessages);
      return ChatScreen(
        title: _showingScheduledMessages
            ? l10n.scheduledMessages
            : _activeForumTopicName ??
                  (thread.summary.isSavedMessages
                      ? l10n.savedMessages
                      : thread.summary.title),
        chatKind: thread.summary.kind,
        canSendText:
            thread.summary.kind == TelegramChatKind.privateChat ||
            (_sendCapabilities?.canSendText ?? false),
        canSendMedia:
            thread.summary.kind == TelegramChatKind.privateChat ||
            (_sendCapabilities?.canSendAnyMedia ?? false),
        canSendVoiceNote:
            thread.summary.kind == TelegramChatKind.privateChat ||
            (_sendCapabilities?.canSendVoiceNote ?? false),
        footerState: footerState,
        avatarLocalPath: thread.summary.avatarLocalPath,
        presence: _presenceUserId == thread.summary.peerUserId
            ? _presence
            : null,
        memberCount: thread.summary.memberCount,
        activity: widget.runtime.chatActivityFor(_chatId),
        showTypingIndicator: thread.summary.kind != TelegramChatKind.channel,
        sendTranslationsDirectly: widget.composition.preferences.sendDirectly,
        autoplayVideo: widget.composition.preferences.autoplayVideo,
        onTranslateAndSend: isSecretChat || _operationInProgress
            ? null
            : _translateAndSendDraft,
        connectionState: state.connectionState,
        messages: visibleMessages,
        initialDraft: _initialDraft,
        initialMessageId: thread.searchResultMessageId,
        historyState: widget.runtime.historyStateFor(_chatId),
        chatTheme: thread.summary.chatTheme,
        chatBackground: TelegramChatBackgroundSpec.fromTelegram(
          thread.summary.background ??
              (Theme.of(context).brightness == Brightness.dark
                  ? thread.summary.chatTheme?.dark?.background
                  : thread.summary.chatTheme?.light?.background),
        ),
        emptyGreetingSticker: _greetingSticker,
        onSendGreetingSticker: _sendGreetingSticker,
        onRetryHistory: () =>
            unawaited(widget.runtime.loadChatHistory(_chatId)),
        onOpenChatProfile: thread.summary.isSavedMessages
            ? null
            : () => unawaited(
                _openTelegramProfile(
                  chatId: _chatId.value,
                  mediaMessages: thread.messages,
                ),
              ),
        onStartCall: _canCall(thread)
            ? () => unawaited(_startCall(thread))
            : null,
        callLabel: _call == null ? 'Call' : _callStatusLabel(_call!.state),
        onSendText: _operationInProgress
            ? null
            : (text) => unawaited(_sendPlainText(text)),
        onScheduleText:
            _operationInProgress ||
                widget.composition.telegramClient
                    is! TelegramScheduledMessagePort
            ? null
            : (text, scheduleAt) => _schedulePlainText(text, scheduleAt),
        onSendWhenOnlineText:
            _operationInProgress ||
                thread.summary.kind != TelegramChatKind.privateChat ||
                widget.composition.telegramClient
                    is! TelegramScheduledMessagePort
            ? null
            : (text) => _sendWhenOnlineText(text),
        onSendSilentlyText: _operationInProgress
            ? null
            : (text) => _sendSilentlyText(text),
        onDraftChanged:
            _operationInProgress ||
                thread.summary.kind == TelegramChatKind.channel
            ? null
            : _onDraftChanged,
        onSendMedia: _operationInProgress
            ? null
            : () => unawaited(_pickAndSendMedia()),
        onCaptureMedia: _operationInProgress
            ? null
            : () => unawaited(_captureAndSendMedia()),
        onSendContact: _operationInProgress || _chatContent == null
            ? null
            : () => unawaited(_openContactComposer()),
        onSendLocation: _operationInProgress || _chatContent == null
            ? null
            : () => unawaited(_openLocationComposer()),
        onDownloadMedia: _operationInProgress
            ? null
            : (media) {
                final fileId = media.fileId;
                if (fileId != null) {
                  unawaited(
                    _runOperation(() async {
                      final thumbnailFileId = media.thumbnailFileId;
                      if (thumbnailFileId != null &&
                          thumbnailFileId != fileId) {
                        try {
                          await widget.runtime.downloadMedia(thumbnailFileId);
                        } on Object {
                          // A preview is optional; still try to download the media.
                        }
                      }
                      await widget.runtime.downloadMedia(fileId);
                    }),
                  );
                }
              },
        onVisibleMediaChanged: _operationInProgress
            ? null
            : (media) => widget.composition.mediaAutoDownload
                  ?.updateVisibleMedia(media),
        onCancelMediaDownload: (fileId) =>
            unawaited(_cancelMediaDownload(fileId)),
        onOpenMedia: (path) => unawaited(launchUrl(Uri.file(path))),
        onOpenLocation: _openLocation,
        onOpenForumTopics:
            _forumTopics == null ||
                _operationInProgress ||
                (thread.summary.kind != TelegramChatKind.supergroup &&
                    thread.summary.kind != TelegramChatKind.channel)
            ? null
            : () => unawaited(_openForumTopics()),
        onOpenScheduledMessages:
            _scheduledMessages == null || _operationInProgress
            ? null
            : () => unawaited(_openScheduledMessages()),
        onCloseScheduledMessages: _showingScheduledMessages
            ? _closeScheduledMessages
            : null,
        onCloseForumTopic: _activeForumTopicId == null
            ? null
            : _closeForumTopic,
        onPayInvoice: _payments == null || _operationInProgress
            ? null
            : (message) => unawaited(_openInvoicePayment(message)),
        onOpenTelegramProfile: _openTelegramProfile,
        onTranslateDraft: isSecretChat || _operationInProgress
            ? null
            : (text) => unawaited(_translateDraft(text)),
        onTranslateMessage: isSecretChat || _operationInProgress
            ? null
            : (message) => unawaited(_translateMessage(message)),
        customEmojiPort: _stickerPort,
        customEmojiMediaPort: _mediaPort,
        onReplyText: _messageActions == null || _operationInProgress
            ? null
            : (text, message) => unawaited(_replyText(text, message)),
        onEditMessage: _messageActions == null || _operationInProgress
            ? null
            : (message) => unawaited(_editMessage(message)),
        onDeleteMessage: _messageActions == null || _operationInProgress
            ? null
            : (message) => unawaited(_deleteMessage(message)),
        onDeleteSelectedMessages:
            _messageActions is! TelegramBulkMessageActionsPort ||
                _operationInProgress
            ? null
            : (messages) => _deleteSelectedMessages(messages),
        onForwardSelectedMessages:
            _messageActions is! TelegramBulkMessageActionsPort ||
                _operationInProgress
            ? null
            : (messages) => _forwardSelectedMessages(messages),
        onPinMessage: _messageActions == null || _operationInProgress
            ? null
            : (message, pinned) => _setMessagePinned(message, pinned),
        onForwardMessage: _messageActions == null || _operationInProgress
            ? null
            : (message) => unawaited(_forwardMessage(message)),
        onRetryMessage: _messageRetry == null || _operationInProgress
            ? null
            : (message) => unawaited(_retryFailedMessage(message)),
        loadAvailableReactions: _messageReactions?.loadAvailableReactions,
        onToggleReaction: _messageReactions == null || _operationInProgress
            ? null
            : (message, reaction, selected) =>
                  _setMessageReaction(message, reaction, selected),
        onVotePoll: _pollPort == null || _operationInProgress
            ? null
            : (message, optionIds) => _setPollAnswer(message, optionIds),
        onCreatePoll: _pollPort == null || _operationInProgress
            ? null
            : () => unawaited(_openPollComposer()),
        onOpenStickerPicker: _stickerPort == null || _operationInProgress
            ? null
            : () => unawaited(_openStickerPicker()),
        onInlineButton: _botPort == null || _operationInProgress
            ? null
            : (message, button) => _pressInlineButton(message, button),
        loadMessageCapabilities: _messageCapabilities == null
            ? null
            : (message) => _messageCapabilities!.getMessageCapabilities(
                chatId: _chatId,
                messageId: message.identity.messageId,
              ),
        loadSenderRole:
            widget.composition.telegramClient is TelegramChatMemberPort
            ? (message) =>
                  (widget.composition.telegramClient as TelegramChatMemberPort)
                      .getChatMemberInfo(
                        chatId: _chatId,
                        sender: message.sender!,
                      )
            : null,
        resolveServiceMessageText:
            widget.composition.telegramClient is TelegramServiceMessageTextPort
            ? (service, locale, subjectName) =>
                  (widget.composition.telegramClient
                          as TelegramServiceMessageTextPort)
                      .resolveServiceMessageText(
                        service: service,
                        locale: locale,
                        subjectName: subjectName,
                      )
            : null,
        onSendVoiceNote: _operationInProgress
            ? null
            : () => unawaited(_recordAndSendVoiceNote()),
        onStartVoiceTranslation: _isSecretChat || _operationInProgress
            ? null
            : () => _voiceTranslationStart = _startVoiceTranslation(),
        onFinishVoiceTranslation: _isSecretChat
            ? null
            : () => unawaited(_finishVoiceTranslation()),
        onCancelVoiceTranslation: _isSecretChat
            ? null
            : () => unawaited(_cancelVoiceTranslation()),
        voiceTranslationRecording: _voiceTranslationRecording,
        onOpenSettings: () => unawaited(_openPreferences()),
        onOpenNativeFeatures: () => unawaited(_openNativeFeatures()),
        operationInProgress: _operationInProgress,
        onCancelOperation: _cancelOperation == null
            ? null
            : () => unawaited(_cancelActiveOperation()),
      );
    },
  );

  bool _canCall(ChatThreadPresentation thread) =>
      widget.composition.calls.isAvailable &&
      thread.summary.kind == TelegramChatKind.privateChat &&
      thread.summary.peerUserId != null;

  Future<void> _startCall(ChatThreadPresentation thread) async {
    final userId = thread.summary.peerUserId;
    if (userId == null) return;
    try {
      final availabilityPort =
          widget.composition.telegramClient is TelegramCallAvailabilityPort
          ? widget.composition.telegramClient as TelegramCallAvailabilityPort
          : null;
      if (availabilityPort != null) {
        final availability = await availabilityPort.getCallAvailability(
          userId: userId,
        );
        if (availability == TelegramCallAvailability.restricted) {
          await _showCallRestrictionDialog(thread.summary.title);
          return;
        }
      }
      final current = _call;
      final int callId;
      if (current != null && current.userId == userId) {
        if (current.state == TelegramCallState.pending && !current.isOutgoing) {
          await widget.composition.calls.acceptIncoming(
            callId: current.id,
            protocol: TelegramCallsCoordinator.defaultProtocol,
          );
          callId = current.id;
        } else {
          throw StateError(
            'A call is already active or connecting for this conversation',
          );
        }
      } else {
        callId = await widget.composition.calls.createOutgoing(
          userId: userId,
          protocol: TelegramCallsCoordinator.defaultProtocol,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Calling ${thread.summary.title} (#$callId)…')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Call could not start: $error')));
    }
  }

  Future<void> _showCallRestrictionDialog(String title) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Invite via Link'),
        content: Text(
          '$title restricts who can call them. Send them an invite link to a call instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Send Invite Link'),
          ),
        ],
      ),
    );
  }

  Future<void> _openNativeFeatures() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TelegramNativeFeaturesScreen(
          client: widget.composition.telegramClient,
          chatId: _chatId,
          peerUserId: widget.initialThread.summary.peerUserId,
        ),
      ),
    );
  }

  void _openLocation(TelegramMediaAttachment media) {
    final latitude = media.latitude;
    final longitude = media.longitude;
    if (latitude == null || longitude == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
    unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
  }

  Future<void> _openInvoicePayment(LocalMessageState message) async {
    final payments = _payments;
    if (payments == null) return;
    await _runOperation(() async {
      final form = await payments.getPaymentForm(
        chatId: _chatId,
        messageId: message.identity.messageId,
      );
      if (form.starCount > 0) {
        final result = await payments.submitPaymentForm(
          chatId: _chatId,
          messageId: message.identity.messageId,
          paymentFormId: form.id,
        );
        if (!mounted) return;
        if (!result.success) {
          _showSafeMessage('Payment was not completed');
          return;
        }
        final verificationUrl = result.verificationUrl;
        if (verificationUrl.isNotEmpty) {
          final uri = Uri.tryParse(verificationUrl);
          if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
            throw const FormatException(
              'Payment verification URL is not HTTPS',
            );
          }
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TelegramWebAppScreen(uri: uri),
            ),
          );
        } else {
          _showSafeMessage('Payment completed');
        }
        return;
      }
      final providerUrl = form.providerUrl;
      if (providerUrl != null && providerUrl.isNotEmpty) {
        final uri = Uri.tryParse(providerUrl);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          throw const FormatException('Payment provider URL is not HTTPS');
        }
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TelegramWebAppScreen(uri: uri),
          ),
        );
        return;
      }
      if (mounted) {
        _showSafeMessage(
          form.starCount > 0
              ? 'Payment form ready · ${form.starCount} Stars'
              : 'Payment form ready',
        );
      }
    });
  }

  Future<void> _openForumTopics() async {
    final port = _forumTopics;
    if (port == null) return;
    List<TelegramForumTopic>? topics;
    await _runOperation(() async {
      topics = await port.loadForumTopics(chatId: _chatId);
    });
    final loadedTopics = topics;
    if (!mounted || loadedTopics == null) return;
    final selectedTopic = await showModalBottomSheet<TelegramForumTopic>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: loadedTopics.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No forum topics'),
              )
            : ListView.builder(
                shrinkWrap: true,
                itemCount: loadedTopics.length,
                itemBuilder: (context, index) {
                  final topic = loadedTopics[index];
                  return ListTile(
                    leading: Icon(
                      topic.isGeneral
                          ? Icons.home_outlined
                          : Icons.forum_outlined,
                    ),
                    title: Text(
                      topic.name.isEmpty ? 'Unnamed topic' : topic.name,
                    ),
                    subtitle: Text(
                      [
                        '#${topic.messageThreadId}',
                        if (topic.isClosed) 'Closed',
                        if (topic.unreadCount > 0)
                          '${topic.unreadCount} unread',
                      ].join(' · '),
                    ),
                    trailing: topic.isPinned
                        ? const Icon(Icons.push_pin_outlined, size: 18)
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(topic),
                  );
                },
              ),
      ),
    );
    if (selectedTopic == null || !mounted) return;
    await _openForumTopicHistory(selectedTopic);
  }

  Future<void> _openScheduledMessages() async {
    final port = _scheduledMessages;
    if (port == null) return;
    List<TelegramScheduledMessage>? scheduled;
    await _runOperation(() async {
      scheduled = await port.loadScheduledMessages(chatId: _chatId);
    });
    final loaded = scheduled;
    if (!mounted || loaded == null) return;
    setState(() {
      _showingScheduledMessages = true;
      _scheduledVisibleMessages = loaded
          .map((item) => _toLocalScheduledMessage(item.message))
          .toList(growable: false);
    });
  }

  void _closeScheduledMessages() {
    if (!mounted) return;
    setState(() {
      _showingScheduledMessages = false;
      _scheduledVisibleMessages = const [];
    });
  }

  static LocalMessageState _toLocalScheduledMessage(
    TelegramMessageUpdate update,
  ) => LocalMessageState(
    identity: MessageIdentity(
      chatId: update.chatId,
      messageId: update.messageId,
    ),
    originalText: update.text,
    isOutgoing: update.isOutgoing,
    delivery: update.delivery,
    media: update.media,
    entities: update.entities,
    unsupportedContentType: update.unsupportedContentType,
    sender: update.sender,
    dateUnixSeconds: update.dateUnixSeconds,
    status: update.status,
    mediaAlbumId: update.mediaAlbumId,
    canRetry: update.canRetry,
    reactions: update.reactions,
  );

  Future<void> _openForumTopicHistory(TelegramForumTopic topic) async {
    final port = _forumTopics;
    if (port == null) return;
    List<TelegramMessageUpdate>? history;
    await _runOperation(() async {
      history = await port.loadForumTopicHistory(
        chatId: _chatId,
        messageThreadId: topic.messageThreadId,
      );
    });
    final loadedHistory = history;
    if (!mounted || loadedHistory == null) return;
    for (final message in loadedHistory) {
      _forumTopicReducer.applyHistory(message);
    }
    setState(() {
      _activeForumTopicId = topic.messageThreadId;
      _activeForumTopicName = topic.name.isEmpty
          ? 'Topic #${topic.messageThreadId}'
          : topic.name;
    });
    unawaited(_loadDraft());
  }

  void _closeForumTopic() {
    if (!mounted) return;
    setState(() {
      _activeForumTopicId = null;
      _activeForumTopicName = null;
    });
    unawaited(_loadDraft());
  }

  static String _callStatusLabel(TelegramCallState state) => switch (state) {
    TelegramCallState.pending => 'Incoming call',
    TelegramCallState.exchangingKey => 'Connecting call',
    TelegramCallState.ready => 'Call connected',
    TelegramCallState.hangingUp => 'Ending call',
    TelegramCallState.discarded => 'Call ended',
    TelegramCallState.error => 'Call failed',
    _ => 'Call',
  };

  ChatThreadPresentation? _findThread(ChatListPresentationState state) {
    for (final thread in state.threads) {
      if (thread.summary.chatId == _chatId) {
        return thread;
      }
    }
    return null;
  }

  Future<void> _openPreferences() async {
    final state = widget.runtime.presentationState;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PreferencesScreen(
          preferences: widget.composition.preferences,
          chatId: _chatId,
          subscription: state.subscription,
          onRefreshSubscription: widget.runtime.refreshSubscription,
          onSave: widget.composition.persistPreferences,
          onOpenSupportTelegram: widget.composition.openSupportTelegram,
          onOpenSupportEmail: widget.composition.openSupportEmail,
          onOpenPaymentPurchase: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PaymentPurchaseScreen(
                loadOptions: widget.composition.loadPaymentOptions,
                issueInvoice: widget.composition.issuePaymentInvoice,
                onIssued: widget.runtime.refreshBackendMetadata,
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openTelegramProfile({
    int? chatId,
    int? userId,
    String? username,
    List<LocalMessageState> mediaMessages = const [],
  }) async {
    final client = widget.composition.telegramClient;
    if (client is! TelegramPeerProfilePort) return;
    final profilePort = client as TelegramPeerProfilePort;
    int? mediaNextFromMessageId;
    // The local projection may not contain older media yet. Ask TDLib for a
    // bounded shared-media page when the profile is opened, but keep the
    // profile usable if that optional capability is unavailable or fails.
    final mediaPort = client is TelegramChatMediaSearchPort
        ? client as TelegramChatMediaSearchPort
        : null;
    if (mediaMessages.isEmpty && chatId != null && mediaPort != null) {
      try {
        final page = await mediaPort.searchChatMediaPage(chatId, limit: 50);
        mediaNextFromMessageId = page.nextFromMessageId;
        mediaMessages = page.messages
            .where((update) => update.media != null)
            .map(
              (update) => LocalMessageState(
                identity: MessageIdentity(
                  chatId: update.chatId,
                  messageId: update.messageId,
                ),
                originalText: update.text,
                isOutgoing: update.isOutgoing,
                delivery: update.delivery,
                media: update.media,
                entities: update.entities,
                unsupportedContentType: update.unsupportedContentType,
                sender: update.sender,
                dateUnixSeconds: update.dateUnixSeconds,
                status: update.status,
                mediaAlbumId: update.mediaAlbumId,
                canRetry: update.canRetry,
                reactions: update.reactions,
              ),
            )
            .toList(growable: false);
      } on Object {
        // Shared media is supplementary profile data; do not block profile
        // navigation when Telegram cannot provide it right now.
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TelegramPeerProfileScreen(
          port: profilePort,
          mediaPort: mediaPort,
          memberPort:
              widget.composition.telegramClient is TelegramChatMemberPort
              ? widget.composition.telegramClient as TelegramChatMemberPort
              : null,
          invitePort:
              widget.composition.telegramClient is TelegramChatInvitePort
              ? widget.composition.telegramClient as TelegramChatInvitePort
              : null,
          mediaNextFromMessageId: mediaNextFromMessageId,
          chatId: chatId,
          userId: userId,
          username: username,
          mediaMessages: mediaMessages,
        ),
      ),
    );
  }

  TelegramMessageActionsPort? get _messageActions =>
      widget.composition.messageActions;

  TelegramMessageRetryPort? get _messageRetry =>
      widget.composition.telegramClient is TelegramMessageRetryPort
      ? widget.composition.telegramClient as TelegramMessageRetryPort
      : null;

  TelegramMessageCapabilitiesPort? get _messageCapabilities =>
      widget.composition.telegramClient is TelegramMessageCapabilitiesPort
      ? widget.composition.telegramClient as TelegramMessageCapabilitiesPort
      : null;

  TelegramMessageReactionsPort? get _messageReactions =>
      widget.composition.telegramClient is TelegramMessageReactionsPort
      ? widget.composition.telegramClient as TelegramMessageReactionsPort
      : null;

  TelegramStickerPort? get _stickerPort =>
      widget.composition.telegramClient is TelegramStickerPort
      ? widget.composition.telegramClient as TelegramStickerPort
      : null;

  TelegramMediaPort? get _mediaPort =>
      widget.composition.telegramClient is TelegramMediaPort
      ? widget.composition.telegramClient as TelegramMediaPort
      : null;

  Future<void> _openStickerPicker() async {
    final port = _stickerPort;
    if (port == null || !mounted) return;
    final sticker = await showDialog<TelegramSticker>(
      context: context,
      builder: (_) => TelegramStickerPickerDialog(port: port),
    );
    if (sticker == null || !mounted) return;
    await _runOperation(() async {
      await port.sendSticker(
        chatId: _chatId,
        sticker: sticker,
        idempotencyKey:
            'sticker:${_chatId.value}:${sticker.fileId}:${DateTime.now().microsecondsSinceEpoch}',
      );
    });
  }

  Future<void> _setMessageReaction(
    LocalMessageState message,
    TelegramAvailableReaction reaction,
    bool selected,
  ) async {
    await _messageReactions!.setMessageReaction(
      chatId: _chatId,
      messageId: message.identity.messageId,
      reaction: reaction,
      selected: selected,
    );
  }

  TelegramPollPort? get _pollPort =>
      widget.composition.telegramClient is TelegramPollPort
      ? widget.composition.telegramClient as TelegramPollPort
      : null;

  Future<void> _setPollAnswer(
    LocalMessageState message,
    List<int> optionIds,
  ) async {
    await _pollPort!.setPollAnswer(
      chatId: _chatId,
      messageId: message.identity.messageId,
      optionIds: optionIds,
    );
  }

  Future<void> _openPollComposer() async {
    final result = await showDialog<_PollDraft>(
      context: context,
      builder: (_) => const _PollComposerDialog(),
    );
    if (result == null || !mounted) return;
    await _runOperation(() async {
      await _pollPort!.sendPoll(
        chatId: _chatId,
        question: result.question,
        options: result.options,
        isAnonymous: result.isAnonymous,
        allowsMultipleAnswers: result.allowsMultipleAnswers,
        allowsRevoting: result.allowsRevoting,
        isQuiz: result.isQuiz,
        correctOptionId: result.correctOptionId,
        explanation: result.explanation,
        idempotencyKey:
            'poll-${_chatId.value}-${DateTime.now().microsecondsSinceEpoch}',
      );
    });
  }

  TelegramBotPort? get _botPort =>
      widget.composition.telegramClient is TelegramBotPort
      ? widget.composition.telegramClient as TelegramBotPort
      : null;

  Future<void> _pressInlineButton(
    LocalMessageState message,
    TelegramInlineButton button,
  ) async {
    final url = button.url;
    if (button.kind == TelegramInlineButtonKind.url) {
      final uri = Uri.tryParse(url ?? '');
      if (uri == null || uri.scheme != 'https' || !await launchUrl(uri)) {
        if (mounted) _showBotFeedback('This link is not available.');
      }
      return;
    }
    if (button.kind == TelegramInlineButtonKind.webApp) {
      final botUserId = message.sender?.id;
      if (botUserId == null || url == null) return;
      try {
        final uri = await _botPort!.openWebApp(
          chatId: _chatId,
          botUserId: botUserId,
          url: url,
        );
        if (mounted) {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => TelegramWebAppScreen(uri: uri),
            ),
          );
        }
      } on Object {
        if (mounted) _showBotFeedback('Web App could not open.');
      }
      return;
    }
    final data = button.data;
    if (data == null) return;
    try {
      final answer = await _botPort!.getCallbackQueryAnswer(
        chatId: _chatId,
        messageId: message.identity.messageId,
        data: data,
      );
      if (answer.url case final answerUrl?) {
        final uri = Uri.tryParse(answerUrl);
        if (uri != null && uri.scheme == 'https') await launchUrl(uri);
      }
      if (answer.text.isNotEmpty && mounted) _showBotFeedback(answer.text);
    } on Object {
      if (mounted) _showBotFeedback('Bot action failed.');
    }
  }

  void _showBotFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  TelegramChatSendCapabilitiesPort? get _chatSendCapabilities =>
      widget.composition.telegramClient is TelegramChatSendCapabilitiesPort
      ? widget.composition.telegramClient as TelegramChatSendCapabilitiesPort
      : null;

  TelegramChatContentPort? get _chatContent =>
      widget.composition.telegramClient is TelegramChatContentPort
      ? widget.composition.telegramClient as TelegramChatContentPort
      : null;

  Future<void> _openContactComposer() async {
    final contacts = widget.runtime.presentationState.threads
        .map((thread) => thread.summary)
        .where(
          (summary) =>
              summary.kind == TelegramChatKind.privateChat &&
              !summary.isSavedMessages &&
              summary.peerUserId != null,
        )
        .toList(growable: false);
    final contact = await showDialog<TelegramContactDraft>(
      context: context,
      builder: (_) => _TelegramContactPickerDialog(contacts: contacts),
    );
    if (contact == null || !mounted) return;
    await _runOperation(() async {
      await _chatContent!.sendContact(
        chatId: _chatId,
        contact: contact,
        idempotencyKey: 'contact-${DateTime.now().microsecondsSinceEpoch}',
        messageThreadId: _activeForumTopicId,
      );
    });
  }

  Future<void> _openLocationComposer() async {
    final latitude = TextEditingController();
    final longitude = TextEditingController();
    final livePeriod = TextEditingController(text: '0');
    try {
      final location = await showDialog<TelegramLocationDraft>(
        context: context,
        builder: (context) => _CrossgramLocationDialog(
          latitude: latitude,
          longitude: longitude,
          livePeriod: livePeriod,
        ),
      );
      if (location == null || !mounted) return;
      await _runOperation(() async {
        await _chatContent!.sendLocation(
          chatId: _chatId,
          location: location,
          idempotencyKey: 'location-${DateTime.now().microsecondsSinceEpoch}',
          messageThreadId: _activeForumTopicId,
        );
      });
    } finally {
      latitude.dispose();
      longitude.dispose();
      livePeriod.dispose();
    }
  }

  Future<TelegramChatSendCapabilities?> _currentSendCapabilities({
    ChatId? chatId,
  }) async {
    final port = _chatSendCapabilities;
    if (port == null) {
      final targetKind = chatId == null
          ? widget.initialThread.summary.kind
          : widget.runtime.presentationState.threads
                .where((thread) => thread.summary.chatId == chatId)
                .firstOrNull
                ?.summary
                .kind;
      return targetKind == TelegramChatKind.privateChat
          ? const TelegramChatSendCapabilities.allAllowed()
          : null;
    }
    try {
      final capabilities = await port.getChatSendCapabilities(
        chatId ?? _chatId,
      );
      if (mounted && chatId == null) {
        setState(() => _sendCapabilities = capabilities);
      }
      return capabilities;
    } on Object {
      return null;
    }
  }

  Future<bool> _maySendText({ChatId? chatId}) async {
    final capabilities = await _currentSendCapabilities(chatId: chatId);
    if (capabilities?.canSendText == true) return true;
    if (mounted) {
      _showSafeMessage(appLocalizationsOf(context).telegramActionNotAllowed);
    }
    return false;
  }

  Future<void> _pickAndSendMedia() async {
    final files = await openFiles();
    if (files.isEmpty || !mounted) return;
    await _sendMediaQueue(files);
  }

  Future<void> _captureAndSendMedia() async {
    final captured = await showCameraMediaCaptureDialog(context);
    if (captured == null || !mounted) return;
    await _runOperation(() async {
      final result = await _sendMediaFile(
        path: captured.file.path,
        fileName: captured.file.name,
        mimeType: captured.isVideoNote ? 'video/mp4' : 'image/jpeg',
        kind: captured.isVideoNote
            ? TelegramMediaKind.video
            : TelegramMediaKind.photo,
        durationSeconds: captured.durationSeconds,
        isVideoNote: captured.isVideoNote,
        videoLength: captured.videoLength,
      );
      if (!mounted || result == null) return;
      _showSendResult(result.status);
    });
  }

  Future<void> _sendMediaQueue(List<XFile> files) async {
    var cancelQueue = false;
    await _runOperation(
      () async {
        final l10n = appLocalizationsOf(context);
        final prepared = files
            .map((file) {
              final extension = file.name.split('.').last.toLowerCase();
              final mimeType = file.mimeType ?? '';
              return TelegramOutgoingMedia(
                path: file.path,
                fileName: file.name,
                mimeType: mimeType,
                kind: _mediaKind(mimeType, extension),
              );
            })
            .toList(growable: false);
        if (prepared.length >= 2 &&
            prepared.length <= 10 &&
            prepared.every(
              (media) =>
                  media.kind == TelegramMediaKind.photo ||
                  media.kind == TelegramMediaKind.video,
            )) {
          final capabilities = await _currentSendCapabilities();
          if (!mounted || cancelQueue) return;
          if (capabilities != null &&
              prepared.every((media) => capabilities.allows(media.kind))) {
            _showSafeMessage(
              l10n.sendingMediaQueueItem(prepared.length, prepared.length),
            );
            final sentIds = await widget.composition.sendMediaAlbum(
              chatId: _chatId,
              media: prepared,
              messageThreadId: _activeForumTopicId,
            );
            if (mounted && sentIds.isNotEmpty) {
              _showSafeMessage(l10n.mediaAlbumSent);
            }
            return;
          }
        }
        for (var index = 0; index < files.length; index++) {
          if (!mounted || cancelQueue) return;
          final file = files[index];
          final extension = file.name.split('.').last.toLowerCase();
          final mimeType = file.mimeType ?? '';
          final kind = _mediaKind(mimeType, extension);
          final capabilities = await _currentSendCapabilities();
          if (!mounted || cancelQueue) return;
          if (capabilities == null || !capabilities.allows(kind)) {
            _showSafeMessage(l10n.telegramActionNotAllowed);
            continue;
          }
          _showSafeMessage(l10n.sendingMediaQueueItem(index + 1, files.length));
          final result = await _sendMediaFile(
            path: file.path,
            fileName: file.name,
            mimeType: mimeType,
            kind: kind,
          );
          if (result != null) _showSendResult(result.status);
        }
      },
      cancel: () async {
        cancelQueue = true;
      },
    );
  }

  TelegramMediaKind _mediaKind(String mimeType, String extension) {
    return switch (mimeType.split('/').first) {
      'image' => TelegramMediaKind.photo,
      'video' when extension == 'mp4' => TelegramMediaKind.video,
      'video' => TelegramMediaKind.document,
      'audio' => TelegramMediaKind.audio,
      _ when const {'jpg', 'jpeg', 'png', 'webp', 'bmp'}.contains(extension) =>
        TelegramMediaKind.photo,
      _ when extension == 'mp4' => TelegramMediaKind.video,
      _
          when const {
            'mp3',
            'm4a',
            'aac',
            'wav',
            'flac',
            'ogg',
          }.contains(extension) =>
        TelegramMediaKind.audio,
      _ => TelegramMediaKind.document,
    };
  }

  Future<SafeTelegramSendResult?> _sendMediaFile({
    required String path,
    required String fileName,
    required String mimeType,
    required TelegramMediaKind kind,
    int? durationSeconds,
    bool isVideoNote = false,
    int? videoLength,
  }) async {
    final capabilities = await _currentSendCapabilities();
    if (capabilities == null || !capabilities.allows(kind)) {
      if (mounted) {
        _showSafeMessage(appLocalizationsOf(context).telegramActionNotAllowed);
      }
      return null;
    }
    final activity = switch (kind) {
      TelegramMediaKind.photo => TelegramChatActivityKind.uploadingPhoto,
      TelegramMediaKind.video => TelegramChatActivityKind.uploadingVideo,
      TelegramMediaKind.document => TelegramChatActivityKind.uploadingDocument,
      _ => null,
    };
    await _setChatActivity(activity);
    try {
      return await widget.composition.sendMedia(
        chatId: _chatId,
        media: TelegramOutgoingMedia(
          path: path,
          fileName: fileName,
          mimeType: mimeType,
          kind: kind,
          durationSeconds: durationSeconds,
          isVideoNote: isVideoNote,
          videoLength: videoLength,
        ),
        messageThreadId: _activeForumTopicId,
      );
    } finally {
      await _setChatActivity(null);
    }
  }

  Future<void> _cancelMediaDownload(int fileId) async {
    try {
      await widget.runtime.cancelMediaDownload(fileId);
    } on Object {
      if (mounted) {
        _showSafeMessage(appLocalizationsOf(context).chatActionFailed);
      }
    }
  }

  Future<void> _sendPlainText(String text) async {
    if (!await _maySendText()) return;
    await _runOperation(() async {
      final result = await widget.composition.sendPlainText(
        chatId: _chatId,
        text: text,
        messageThreadId: _activeForumTopicId,
      );
      _showSendResult(result.status);
      _draftSaveTimer?.cancel();
      _pendingDraftText = '';
      _draftSavePending = false;
      await _saveDraft('');
    }, cancel: _outgoing.cancel);
  }

  Future<void> _schedulePlainText(String text, DateTime scheduleAt) async {
    if (!await _maySendText()) return;
    await _runOperation(() async {
      final result = await widget.composition.sendScheduledText(
        chatId: _chatId,
        text: text,
        scheduleAt: scheduleAt,
        messageThreadId: _activeForumTopicId,
      );
      _showSendResult(result.status);
      _draftSaveTimer?.cancel();
      _pendingDraftText = '';
      _draftSavePending = false;
      await _saveDraft('');
    }, cancel: _outgoing.cancel);
  }

  Future<void> _sendWhenOnlineText(String text) async {
    if (!await _maySendText()) return;
    await _runOperation(() async {
      final result = await widget.composition.sendWhenOnlineText(
        chatId: _chatId,
        text: text,
        messageThreadId: _activeForumTopicId,
      );
      _showSendResult(result.status);
      _draftSaveTimer?.cancel();
      _pendingDraftText = '';
      _draftSavePending = false;
      await _saveDraft('');
    }, cancel: _outgoing.cancel);
  }

  Future<void> _sendSilentlyText(String text) async {
    if (!await _maySendText()) return;
    await _runOperation(() async {
      final result = await widget.composition.sendSilentlyText(
        chatId: _chatId,
        text: text,
        messageThreadId: _activeForumTopicId,
      );
      _showSendResult(result.status);
      _draftSaveTimer?.cancel();
      _pendingDraftText = '';
      _draftSavePending = false;
      await _saveDraft('');
    }, cancel: _outgoing.cancel);
  }

  TelegramChatDraftPort? get _chatDrafts =>
      widget.composition.telegramClient is TelegramChatDraftPort
      ? widget.composition.telegramClient as TelegramChatDraftPort
      : null;

  Future<void> _loadDraft() async {
    final drafts = _chatDrafts;
    if (drafts == null) return;
    try {
      final draft = await drafts.loadChatDraft(
        chatId: _chatId,
        messageThreadId: _activeForumTopicId,
      );
      if (mounted) {
        final text = draft?.text ?? '';
        _safeSetState(() {
          _initialDraft = text;
          _pendingDraftText = text;
          _draftSavePending = false;
        });
      }
    } on Object {
      // Draft loading is optional; keep the composer usable if unavailable.
    }
  }

  Future<void> _saveDraft(String text) async {
    final drafts = _chatDrafts;
    if (drafts == null) return;
    try {
      await drafts.saveChatDraft(
        chatId: _chatId,
        text: text,
        messageThreadId: _activeForumTopicId,
      );
    } on Object {
      // A draft failure must never block typing or sending.
    }
  }

  Future<void> _translateDraft(String text) async {
    if (_isSecretChat) return;
    if (!await _maySendText()) return;
    await _runOperation(() async {
      await _outgoing.translate(text);
      if (!mounted) return;
      final state = _outgoing.state;
      if (state.phase == OutgoingTranslationPhase.preview &&
          state.previewText != null) {
        final edited = await _editPreview(
          title: appLocalizationsOf(context).translationPreview,
          source: state.sourceText,
          initialValue: state.previewText!,
        );
        if (edited == null || !mounted) return;
        _outgoing.editPreview(edited);
        await _outgoing.sendPreview();
      }
      if (!mounted) return;
      _showOutgoingState(_outgoing.state);
    });
  }

  Future<bool> _translateAndSendDraft(String text) async {
    if (_isSecretChat) return false;
    if (!await _maySendText()) return false;
    var sentOrUncertain = false;
    await _runOperation(() async {
      await _outgoing.translate(text);
      if (!mounted) return;
      final state = _outgoing.state;
      _showOutgoingState(state);
      sentOrUncertain =
          state.phase == OutgoingTranslationPhase.sent ||
          state.phase == OutgoingTranslationPhase.sendUncertain;
    });
    return sentOrUncertain;
  }

  Future<void> _translateMessage(LocalMessageState message) async {
    if (_isSecretChat) return;
    if (_operationInProgress || !mounted) return;
    var query = '';
    var targetLanguage = widget.composition.preferences
        .settingsFor(message.identity.chatId)
        .targetLanguage;
    var showingLanguages = true;
    var translating = false;
    String? translatedText;
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final normalizedQuery = query.trim().toLowerCase();
          final languages = translationLanguages
              .where(
                (language) =>
                    normalizedQuery.isEmpty ||
                    language.name.toLowerCase().contains(normalizedQuery) ||
                    language.code.toLowerCase().contains(normalizedQuery),
              )
              .toList(growable: false);

          Future<void> translateTo(String language) async {
            setDialogState(() {
              targetLanguage = language;
              showingLanguages = false;
              translating = true;
              translatedText = null;
              errorText = null;
            });
            try {
              final result = await widget.runtime.translateMessagePreview(
                chatId: message.identity.chatId,
                messageId: message.identity.messageId,
                targetLanguage: language,
              );
              if (!dialogContext.mounted) return;
              setDialogState(() {
                translating = false;
                translatedText = result;
                errorText = null;
              });
            } on Object catch (_) {
              if (!dialogContext.mounted) return;
              setDialogState(() {
                translating = false;
                errorText = appLocalizationsOf(dialogContext).translationFailed;
              });
            }
          }

          return AlertDialog(
            title: Row(
              children: [
                Expanded(
                  child: Text(appLocalizationsOf(context).translateMessage),
                ),
                IconButton(
                  tooltip: appLocalizationsOf(context).cancel,
                  onPressed: translating
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            content: SizedBox(
              width: math.min(480, MediaQuery.sizeOf(context).width - 64),
              height: math.min(520, MediaQuery.sizeOf(context).height * .68),
              child: showingLanguages
                  ? Column(
                      children: [
                        TextField(
                          autofocus: true,
                          onChanged: (value) =>
                              setDialogState(() => query = value),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search),
                            hintText: appLocalizationsOf(context)
                                .searchChatsHint,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: languages.length,
                            itemBuilder: (context, index) {
                              final language = languages[index];
                              return ListTile(
                                dense: true,
                                title: Text(language.name),
                                trailing: Text(language.code),
                                selected: language.name == targetLanguage,
                                onTap: () => translateTo(language.name),
                              );
                            },
                          ),
                        ),
                      ],
                    )
                  : translating
                  ? const Center(child: CircularProgressIndicator())
                  : errorText != null
                  ? SelectableText(errorText!)
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(message.originalText),
                          const Divider(height: 24),
                          SelectableText(
                            translatedText ??
                                appLocalizationsOf(context).translationFailed,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            actions: [
              if (!showingLanguages && !translating)
                TextButton.icon(
                  onPressed: () => setDialogState(() {
                    showingLanguages = true;
                    translatedText = null;
                    errorText = null;
                  }),
                  icon: const Icon(Icons.translate),
                  label: Text(appLocalizationsOf(context).targetLanguageLabel),
                ),
              if (!showingLanguages && errorText != null && !translating)
                TextButton(
                  onPressed: () => translateTo(targetLanguage),
                  child: Text(appLocalizationsOf(context).retry),
                ),
              if (!translating)
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(appLocalizationsOf(context).cancel),
                ),
            ],
          );
        },
      ),
    );
  }

  bool get _isSecretChat =>
      widget.initialThread.summary.kind == TelegramChatKind.secretChat;

  Future<void> _replyText(String text, LocalMessageState message) async {
    if (!await _maySendText()) return;
    await _runOperation(() async {
      final result = await widget.composition.replyText(
        chatId: _chatId,
        replyToMessageId: message.identity.messageId,
        text: text,
        messageThreadId: message.messageThreadId,
      );
      _showSendResult(result.status);
    });
  }

  Future<void> _editMessage(LocalMessageState message) async {
    final actions = _messageActions;
    if (actions == null || !message.isOutgoing) return;
    final edited = await _editPreview(
      title: appLocalizationsOf(context).editMessage,
      source: null,
      initialValue: message.originalText,
    );
    if (edited == null || !mounted || edited == message.originalText) return;
    await _runOperation(
      () => message.media == null
          ? actions.editText(
              chatId: _chatId,
              messageId: message.identity.messageId,
              text: edited,
            )
          : actions.editCaption(
              chatId: _chatId,
              messageId: message.identity.messageId,
              caption: edited,
            ),
    );
  }

  Future<void> _deleteMessage(LocalMessageState message) async {
    final actions = _messageActions;
    if (actions == null) return;
    TelegramMessageCapabilities? capabilities;
    if (_messageCapabilities != null) {
      try {
        capabilities = await _messageCapabilities!.getMessageCapabilities(
          chatId: _chatId,
          messageId: message.identity.messageId,
        );
      } on Object {
        return;
      }
    }
    if (!mounted) return;
    final revoke = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appLocalizationsOf(context).deleteMessagePrompt),
        content: Text(appLocalizationsOf(context).deleteMessageExplanation),
        actions: [
          if (capabilities?.canDeleteForSelf ?? true)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(appLocalizationsOf(context).cancel),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(appLocalizationsOf(context).deleteForMe),
          ),
          if (capabilities?.canDeleteForEveryone ?? true)
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(appLocalizationsOf(context).deleteForEveryone),
            ),
        ],
      ),
    );
    if (revoke == null || !mounted) return;
    await _runOperation(
      () => actions.deleteMessage(
        chatId: _chatId,
        messageId: message.identity.messageId,
        revoke: revoke,
      ),
    );
  }

  Future<void> _deleteSelectedMessages(List<LocalMessageState> messages) async {
    final bulk =
        widget.composition.telegramClient as TelegramBulkMessageActionsPort;
    final ids = messages
        .map((message) => message.identity.messageId)
        .where((id) => id > 0)
        .toList(growable: false);
    if (ids.isEmpty) return;
    await _runOperation(
      () => bulk.deleteMessages(chatId: _chatId, messageIds: ids, revoke: true),
    );
  }

  Future<void> _forwardSelectedMessages(
    List<LocalMessageState> messages,
  ) async {
    final bulk =
        widget.composition.telegramClient as TelegramBulkMessageActionsPort;
    final targets = widget.runtime.presentationState.threads
        .where((item) => item.summary.chatId != _chatId)
        .toList(growable: false);
    if (targets.isEmpty) {
      _showSafeMessage(appLocalizationsOf(context).noForwardTargets);
      return;
    }
    final target = await showDialog<ChatId>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(appLocalizationsOf(context).forwardTo),
        children: [
          for (final thread in targets)
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(thread.summary.chatId),
              child: Text(thread.summary.title),
            ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    final ids = messages
        .map((message) => message.identity.messageId)
        .where((id) => id > 0)
        .toList(growable: false);
    if (ids.isEmpty) return;
    final destination = await _currentSendCapabilities(chatId: target);
    final canForward =
        destination != null &&
        messages.every(
          (message) => message.media == null
              ? destination.canSendText
              : destination.allows(message.media!.kind),
        );
    if (!canForward) {
      if (mounted) {
        _showSafeMessage(appLocalizationsOf(context).telegramActionNotAllowed);
      }
      return;
    }
    await _runOperation(
      () => bulk.forwardMessages(
        fromChatId: _chatId,
        messageIds: ids,
        toChatId: target,
      ),
    );
  }

  Future<void> _setMessagePinned(LocalMessageState message, bool pinned) async {
    final actions = _messageActions;
    if (actions == null) return;
    await _runOperation(
      () => actions.setMessagePinned(
        chatId: _chatId,
        messageId: message.identity.messageId,
        pinned: pinned,
      ),
    );
  }

  Future<void> _forwardMessage(LocalMessageState message) async {
    final actions = _messageActions;
    if (actions == null) return;
    final targets = widget.runtime.presentationState.threads
        .where((item) => item.summary.chatId != _chatId)
        .toList(growable: false);
    if (targets.isEmpty) {
      _showSafeMessage(appLocalizationsOf(context).noForwardTargets);
      return;
    }
    final target = await showDialog<ChatId>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(appLocalizationsOf(context).forwardTo),
        children: [
          for (final thread in targets)
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(thread.summary.chatId),
              child: Text(thread.summary.title),
            ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    final destination = await _currentSendCapabilities(chatId: target);
    final canForward = message.media == null
        ? destination?.canSendText == true
        : destination?.allows(message.media!.kind) == true;
    if (!canForward) {
      if (mounted) {
        _showSafeMessage(appLocalizationsOf(context).telegramActionNotAllowed);
      }
      return;
    }
    await _runOperation(
      () => actions.forwardMessage(
        fromChatId: _chatId,
        messageId: message.identity.messageId,
        toChatId: target,
      ),
    );
  }

  Future<void> _retryFailedMessage(LocalMessageState message) async {
    final retryPort = _messageRetry;
    if (retryPort == null || !message.canRetry) return;
    await _runOperation(
      () => retryPort.retryFailedMessage(
        chatId: message.identity.chatId,
        messageId: message.identity.messageId,
      ),
    );
  }

  Future<bool> _maySendVoiceNote() async {
    final capabilities = await _currentSendCapabilities();
    if (capabilities?.canSendVoiceNote == true) return true;
    if (mounted) {
      _showSafeMessage(appLocalizationsOf(context).telegramActionNotAllowed);
    }
    return false;
  }

  Future<void> _recordAndSendVoiceNote() async {
    final recorder = widget.composition.telegramVoiceNoteRecorder;
    if (recorder == null || !await _maySendVoiceNote()) return;
    await _runOperation(() async {
      try {
        await recorder.start();
      } on TelegramVoiceNotePermissionDenied {
        if (mounted) {
          _showSafeMessage(appLocalizationsOf(context).microphoneStartFailed);
        }
        return;
      } on TelegramVoiceNoteUnavailable {
        if (mounted) {
          _showSafeMessage(appLocalizationsOf(context).microphoneStartFailed);
        }
        return;
      }
      await _setChatActivity(TelegramChatActivityKind.recordingVoiceNote);
      if (!mounted) {
        await recorder.cancel();
        await _setChatActivity(null);
        return;
      }
      final shouldSend = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(appLocalizationsOf(context).mediaVoiceMessage),
          content: Text(appLocalizationsOf(context).voiceNoteRecordingNotice),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(appLocalizationsOf(context).cancelRecording),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.stop),
              label: Text(appLocalizationsOf(context).finishRecording),
            ),
          ],
        ),
      );
      if (shouldSend != true) {
        await recorder.cancel();
        await _setChatActivity(null);
        return;
      }
      final recording = await recorder.stop();
      try {
        if (!await _maySendVoiceNote()) return;
        final result = await widget.composition.sendMedia(
          chatId: _chatId,
          media: TelegramOutgoingMedia(
            path: recording.path,
            fileName: 'voice-message.m4a',
            mimeType: 'audio/mp4',
            kind: TelegramMediaKind.voiceNote,
            durationSeconds: recording.durationSeconds,
          ),
          messageThreadId: _activeForumTopicId,
        );
        _showSendResult(result.status);
      } finally {
        await recorder.discard(recording.path);
        await _setChatActivity(null);
      }
    }, cancel: recorder.cancel);
  }

  Future<void> _startVoiceTranslation() async {
    if (!await _maySendText()) return;
    await _runOperation(() async {
      await _voice.pressMic();
      if (!mounted) return;
      if (_voice.state.phase != VoiceTranslationPhase.recording) {
        _showSafeMessage(appLocalizationsOf(context).microphoneStartFailed);
        return;
      }
      if (mounted) setState(() => _voiceTranslationRecording = true);
    }, cancel: _voice.cancel);
  }

  Future<void> _finishVoiceTranslation() async {
    await _voiceTranslationStart;
    _voiceTranslationStart = null;
    if (_voice.state.phase != VoiceTranslationPhase.recording) return;
    if (mounted) setState(() => _voiceTranslationRecording = false);
    await _runOperation(() async {
      await _voice.releaseMic();
      if (!mounted) return;
      final state = _voice.state;
      if (state.phase != VoiceTranslationPhase.preview ||
          state.translatedText == null) {
        _showSafeMessage(appLocalizationsOf(context).translationFailed);
        return;
      }
      final edited = await _editPreview(
        title: appLocalizationsOf(context).voiceTranslation,
        source: state.transcript,
        initialValue: state.translatedText!,
      );
      if (edited == null || !mounted) return;
      _voice.editTranslation(edited);
      await _voice.sendTranslation();
      if (!mounted) return;
      _showVoiceState(_voice.state);
    }, cancel: _voice.cancel);
  }

  Future<void> _cancelVoiceTranslation() async {
    await _voiceTranslationStart;
    _voiceTranslationStart = null;
    if (_voice.state.phase == VoiceTranslationPhase.recording) {
      await _voice.cancel();
    }
    if (mounted && _voiceTranslationRecording) {
      setState(() => _voiceTranslationRecording = false);
    }
  }

  Future<String?> _editPreview({
    required String title,
    required String? source,
    required String initialValue,
  }) async {
    final controller = TextEditingController(text: initialValue);
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (source != null) ...[
                  Text(source),
                  const Divider(height: 24),
                ],
                TextField(
                  controller: controller,
                  minLines: 2,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: appLocalizationsOf(context).textToSend,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(appLocalizationsOf(context).cancel),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text;
                if (value.trim().isNotEmpty) {
                  Navigator.of(dialogContext).pop(value);
                }
              },
              child: Text(appLocalizationsOf(context).send),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _runOperation(
    Future<void> Function() operation, {
    Future<void> Function()? cancel,
  }) async {
    if (_operationInProgress) return;
    setState(() {
      _operationInProgress = true;
      _cancelOperation = cancel;
    });
    try {
      await operation();
    } on Object {
      if (mounted) {
        _showSafeMessage(appLocalizationsOf(context).operationFailed);
      }
    } finally {
      if (mounted) {
        setState(() {
          _operationInProgress = false;
          _cancelOperation = null;
        });
      }
    }
  }

  Future<void> _cancelActiveOperation() async {
    final cancel = _cancelOperation;
    if (cancel == null) return;
    setState(() => _cancelOperation = null);
    try {
      await cancel();
    } on Object {
      if (mounted) {
        _showSafeMessage(appLocalizationsOf(context).cancelUnconfirmed);
      }
    }
  }

  void _showSendResult(SafeTelegramSendStatus status) {
    switch (status) {
      case SafeTelegramSendStatus.sent:
        _showSafeMessage(appLocalizationsOf(context).messageSent);
      case SafeTelegramSendStatus.confirmedNotSent:
        _showSafeMessage(appLocalizationsOf(context).messageNotSent);
      case SafeTelegramSendStatus.unknown:
        _showSafeMessage(appLocalizationsOf(context).sendStatusUnknown);
    }
  }

  void _showOutgoingState(OutgoingTranslationState state) {
    switch (state.phase) {
      case OutgoingTranslationPhase.sent:
        _showSafeMessage(appLocalizationsOf(context).translationSent);
      case OutgoingTranslationPhase.sendUncertain:
        _showSafeMessage(appLocalizationsOf(context).doNotRetryUnknownSend);
      case OutgoingTranslationPhase.failed:
        _showSafeMessage(appLocalizationsOf(context).translationFailed);
      default:
        break;
    }
  }

  void _showVoiceState(VoiceTranslationState state) {
    switch (state.phase) {
      case VoiceTranslationPhase.sent:
        _showSafeMessage(appLocalizationsOf(context).voiceSentAsText);
      case VoiceTranslationPhase.sendUncertain:
        _showSafeMessage(appLocalizationsOf(context).voiceSendNotRetried);
      case VoiceTranslationPhase.failed:
        _showSafeMessage(appLocalizationsOf(context).voiceSendFailed);
      default:
        break;
    }
  }

  void _showSafeMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }
}

final class _PollDraft {
  const _PollDraft({
    required this.question,
    required this.options,
    required this.isAnonymous,
    required this.allowsMultipleAnswers,
    required this.allowsRevoting,
    required this.isQuiz,
    required this.correctOptionId,
    required this.explanation,
  });

  final String question;
  final List<String> options;
  final bool isAnonymous;
  final bool allowsMultipleAnswers;
  final bool allowsRevoting;
  final bool isQuiz;
  final int? correctOptionId;
  final String explanation;
}

final class _PollComposerDialog extends StatefulWidget {
  const _PollComposerDialog();

  @override
  State<_PollComposerDialog> createState() => _PollComposerDialogState();
}

final class _PollComposerDialogState extends State<_PollComposerDialog> {
  final _question = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  final _explanation = TextEditingController();
  bool _anonymous = true;
  bool _multiple = false;
  bool _revoting = false;
  bool _quiz = false;
  int _correct = 0;
  String? _error;

  @override
  void dispose() {
    _question.dispose();
    for (final option in _options) {
      option.dispose();
    }
    _explanation.dispose();
    super.dispose();
  }

  void _submit() {
    final question = _question.text.trim();
    final options = _options
        .map((controller) => controller.text.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    if (question.isEmpty || options.length < 2) {
      setState(() => _error = 'Enter a question and at least two options.');
      return;
    }
    if (_quiz && _correct >= options.length) {
      setState(() => _error = 'Choose a valid correct answer.');
      return;
    }
    Navigator.of(context).pop(
      _PollDraft(
        question: question,
        options: options,
        isAnonymous: _anonymous,
        allowsMultipleAnswers: _multiple && !_quiz,
        allowsRevoting: _revoting && !_quiz,
        isQuiz: _quiz,
        correctOptionId: _quiz ? _correct : null,
        explanation: _explanation.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create poll'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _question,
            autofocus: true,
            maxLength: 255,
            decoration: const InputDecoration(labelText: 'Question'),
          ),
          for (var index = 0; index < _options.length; index++)
            TextField(
              controller: _options[index],
              maxLength: 100,
              decoration: InputDecoration(labelText: 'Option ${index + 1}'),
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Anonymous'),
            value: _anonymous,
            onChanged: (value) => setState(() => _anonymous = value ?? true),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow multiple answers'),
            value: _multiple,
            onChanged: _quiz
                ? null
                : (value) => setState(() => _multiple = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow revoting'),
            value: _revoting,
            onChanged: _quiz
                ? null
                : (value) => setState(() => _revoting = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Quiz'),
            value: _quiz,
            onChanged: (value) => setState(() => _quiz = value ?? false),
          ),
          if (_quiz) ...[
            DropdownButtonFormField<int>(
              initialValue: _correct,
              decoration: const InputDecoration(labelText: 'Correct answer'),
              items: [
                for (var index = 0; index < _options.length; index++)
                  DropdownMenuItem(
                    value: index,
                    child: Text('Option ${index + 1}'),
                  ),
              ],
              onChanged: (value) => setState(() => _correct = value ?? 0),
            ),
            TextField(
              controller: _explanation,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Explanation'),
            ),
          ],
          if (_error case final error?)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Create')),
    ],
  );
}
