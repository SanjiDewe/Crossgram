import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../../../../src/telegram/domain/telegram_sticker_models.dart';
import '../../../../src/telegram/application/telegram_message_capabilities_port.dart';
import '../../../../src/telegram/application/telegram_chat_footer_state.dart';
import '../../../../src/telegram/application/telegram_chat_member_port.dart';
import '../../../../src/telegram/application/telegram_media_port.dart';
import '../../../../src/telegram/application/telegram_sticker_port.dart';
import '../application/chat_history_state.dart';
import '../application/chat_message_reducer.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'telegram_formatted_text.dart';
import 'inline_media_player.dart';
import 'telegram_message_bubble_surface.dart';
import 'telegram_chat_visual_tokens.dart';
import 'telegram_chat_background.dart';
import 'telegram_chat_header_card.dart';

typedef ReplyTextCallback = void Function(
  String text,
  LocalMessageState message,
);

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.title,
    required this.connectionState,
    required this.messages,
    this.initialMessageId,
    this.chatKind = TelegramChatKind.privateChat,
    this.historyState = const ChatHistoryState(phase: ChatHistoryPhase.loaded),
    this.avatarLocalPath,
    this.presence,
    this.activity,
    this.showTypingIndicator = true,
    this.memberCount,
    this.onTranslateAndSend,
    this.sendTranslationsDirectly = false,
    this.autoplayVideo = true,
    this.onSendText,
    this.onScheduleText,
    this.onSendWhenOnlineText,
    this.onSendSilentlyText,
    this.initialDraft = '',
    this.onDraftChanged,
    this.onTranslateDraft,
    this.onTranslateMessage,
    this.customEmojiPort,
    this.customEmojiMediaPort,
    this.onReplyText,
    this.onEditMessage,
    this.onDeleteMessage,
    this.onDeleteSelectedMessages,
    this.onForwardSelectedMessages,
    this.onPinMessage,
    this.onForwardMessage,
    this.onRetryMessage,
    this.onToggleReaction,
    this.onVotePoll,
    this.onCreatePoll,
    this.onOpenStickerPicker,
    this.onInlineButton,
    this.loadAvailableReactions,
    this.onStartVoiceTranslation,
    this.onFinishVoiceTranslation,
    this.onCancelVoiceTranslation,
    this.onSendVoiceNote,
    this.voiceTranslationRecording = false,
    this.onOpenSettings,
    this.onOpenNativeFeatures,
    this.onOpenForumTopics,
    this.onOpenScheduledMessages,
    this.onCloseScheduledMessages,
    this.onCloseForumTopic,
    this.operationInProgress = false,
    this.onCancelOperation,
    this.onDownloadMedia,
    this.onVisibleMediaChanged,
    this.onCancelMediaDownload,
    this.onOpenMedia,
    this.onOpenLocation,
    this.chatTheme,
    this.emptyGreetingSticker,
    this.onSendGreetingSticker,
    this.onPayInvoice,
    this.onOpenChatProfile,
    this.onStartCall,
    this.callLabel,
    this.onOpenTelegramProfile,
    this.onSendMedia,
    this.onCaptureMedia,
    this.onSendContact,
    this.onSendLocation,
    this.onRetryHistory,
    this.loadMessageCapabilities,
    this.loadSenderRole,
    this.resolveServiceMessageText,
    this.canSendText = true,
    this.canSendMedia = true,
    this.canSendVoiceNote = true,
    this.sendRestricted = false,
    this.footerState = TelegramChatFooterState.composer,
    this.chatBackground =
        const TelegramChatBackgroundSpec.unigramLightFallback(),
  });

  final String title;
  final String? avatarLocalPath;
  final TelegramUserPresence? presence;
  final TelegramChatActivityKind? activity;
  final bool showTypingIndicator;
  final int? memberCount;
  final Future<bool> Function(String)? onTranslateAndSend;
  final bool sendTranslationsDirectly;
  final bool autoplayVideo;
  final TelegramConnectionState connectionState;
  final List<LocalMessageState> messages;

  /// A message selected from search that should be brought into view.
  final int? initialMessageId;
  final TelegramChatKind chatKind;
  final ChatHistoryState historyState;
  final ValueChanged<String>? onSendText;
  final Future<void> Function(String text, DateTime scheduleAt)? onScheduleText;
  final Future<void> Function(String text)? onSendWhenOnlineText;
  final Future<void> Function(String text)? onSendSilentlyText;
  final String initialDraft;
  final ValueChanged<String>? onDraftChanged;
  final ValueChanged<String>? onTranslateDraft;
  final ValueChanged<LocalMessageState>? onTranslateMessage;
  final TelegramStickerPort? customEmojiPort;
  final TelegramMediaPort? customEmojiMediaPort;
  final ReplyTextCallback? onReplyText;
  final ValueChanged<LocalMessageState>? onEditMessage;
  final ValueChanged<LocalMessageState>? onDeleteMessage;
  final Future<void> Function(List<LocalMessageState>)?
  onDeleteSelectedMessages;
  final Future<void> Function(List<LocalMessageState>)?
  onForwardSelectedMessages;
  final Future<void> Function(LocalMessageState message, bool pinned)?
  onPinMessage;
  final ValueChanged<LocalMessageState>? onForwardMessage;
  final ValueChanged<LocalMessageState>? onRetryMessage;
  final Future<void> Function(
    LocalMessageState message,
    TelegramAvailableReaction reaction,
    bool selected,
  )?
  onToggleReaction;
  final Future<void> Function(LocalMessageState message, List<int> optionIds)?
  onVotePoll;
  final VoidCallback? onCreatePoll;
  final VoidCallback? onOpenStickerPicker;
  final Future<void> Function(
    LocalMessageState message,
    TelegramInlineButton button,
  )?
  onInlineButton;
  final Future<List<TelegramAvailableReaction>> Function()?
  loadAvailableReactions;
  final VoidCallback? onStartVoiceTranslation;
  final VoidCallback? onFinishVoiceTranslation;
  final VoidCallback? onCancelVoiceTranslation;
  final VoidCallback? onSendVoiceNote;
  final bool voiceTranslationRecording;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenNativeFeatures;
  final VoidCallback? onOpenForumTopics;
  final VoidCallback? onOpenScheduledMessages;
  final VoidCallback? onCloseScheduledMessages;
  final VoidCallback? onCloseForumTopic;
  final bool operationInProgress;
  final VoidCallback? onCancelOperation;
  final ValueChanged<TelegramMediaAttachment>? onDownloadMedia;
  final ValueChanged<List<TelegramMediaAttachment>>? onVisibleMediaChanged;
  final ValueChanged<int>? onCancelMediaDownload;
  final ValueChanged<String>? onOpenMedia;
  final ValueChanged<TelegramMediaAttachment>? onOpenLocation;
  final TelegramChatTheme? chatTheme;
  final TelegramSticker? emptyGreetingSticker;
  final VoidCallback? onSendGreetingSticker;
  final ValueChanged<LocalMessageState>? onPayInvoice;
  final VoidCallback? onOpenChatProfile;
  final VoidCallback? onStartCall;
  final String? callLabel;
  final Future<void> Function({int? userId, String? username})?
  onOpenTelegramProfile;
  final VoidCallback? onSendMedia;
  final VoidCallback? onCaptureMedia;
  final VoidCallback? onSendContact;
  final VoidCallback? onSendLocation;
  final VoidCallback? onRetryHistory;
  final Future<TelegramMessageCapabilities> Function(LocalMessageState)?
  loadMessageCapabilities;
  final Future<TelegramChatMemberInfo> Function(LocalMessageState)?
  loadSenderRole;
  final Future<String?> Function(
    TelegramServiceMessage service,
    String locale,
    String? subjectName,
  )?
  resolveServiceMessageText;
  final bool canSendText;
  final bool canSendMedia;
  final bool canSendVoiceNote;
  final bool sendRestricted;
  final TelegramChatFooterState footerState;
  final TelegramChatBackgroundSpec chatBackground;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draftController = TextEditingController();
  late final ScrollController _messagesController = ScrollController();
  LocalMessageState? _replyingTo;
  final Set<MessageIdentity> _selectedMessages = {};
  final Set<MessageIdentity> _nonCopyableSelectedMessages = {};
  final Map<MessageIdentity, GlobalKey> _messageKeys = {};
  final Map<MessageIdentity, TelegramChatMemberInfo> _senderRoles = {};
  final Set<MessageIdentity> _senderRoleLookups = {};
  final Map<String, Future<String?>> _serviceMessageTexts = {};
  final Set<int> _visibleMediaFileIds = <int>{};
  int _targetRevealAttempts = 0;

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
    if (widget.initialDraft.isNotEmpty) {
      _draftController.text = widget.initialDraft;
      _draftController.selection = TextSelection.collapsed(
        offset: _draftController.text.length,
      );
    }
    _scheduleTargetReveal();
    WidgetsBinding.instance.addPostFrameCallback((_) => _probeVisibleMedia());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSenderRoles());
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDraft != widget.initialDraft &&
        _draftController.text != widget.initialDraft) {
      _draftController.text = widget.initialDraft;
      _draftController.selection = TextSelection.collapsed(
        offset: _draftController.text.length,
      );
    }
    if (oldWidget.initialMessageId != widget.initialMessageId ||
        oldWidget.messages.length != widget.messages.length) {
      _targetRevealAttempts = 0;
      _scheduleTargetReveal();
    }
    final available = widget.messages
        .map((message) => message.identity)
        .toSet();
    _selectedMessages.retainAll(available);
    _nonCopyableSelectedMessages.retainAll(_selectedMessages);
    WidgetsBinding.instance.addPostFrameCallback((_) => _probeVisibleMedia());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSenderRoles());
  }

  void _loadSenderRoles() {
    final loader = widget.loadSenderRole;
    if (loader == null) return;
    final group =
        widget.chatKind == TelegramChatKind.basicGroup ||
        widget.chatKind == TelegramChatKind.supergroup ||
        widget.chatKind == TelegramChatKind.channel;
    if (!group) return;
    for (final message in widget.messages) {
      if (message.sender == null ||
          message.isOutgoing ||
          _senderRoles.containsKey(message.identity) ||
          !_senderRoleLookups.add(message.identity)) {
        continue;
      }
      unawaited(
        loader(message)
            .then((info) {
              if (!mounted) return;
              _safeSetState(() => _senderRoles[message.identity] = info);
            })
            .catchError((_) {
              _senderRoleLookups.remove(message.identity);
            }),
      );
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      _probeVisibleMedia();
    }
    return false;
  }

  void _probeVisibleMedia() {
    if (!mounted || widget.onVisibleMediaChanged == null) return;
    final viewport = MediaQuery.sizeOf(context);
    final seen = <int>{};
    final visibleFileIds = <int>{};
    final visible = <TelegramMediaAttachment>[];
    for (final message in widget.messages) {
      final media = message.media;
      final fileId = media?.fileId;
      if (media == null || fileId == null || !seen.add(fileId)) continue;
      final layoutMessage = message.mediaAlbumId == null
          ? message
          : widget.messages.lastWhere(
              (item) => item.mediaAlbumId == message.mediaAlbumId,
              orElse: () => message,
            );
      final box = _messageKeys[layoutMessage.identity]?.currentContext
          ?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.bottom > 0 &&
          rect.top < viewport.height &&
          rect.right > 0 &&
          rect.left < viewport.width) {
        visibleFileIds.add(fileId);
        if (message.mediaAlbumId == null) {
          visible.add(media);
        } else {
          for (final albumMessage in widget.messages.where(
            (item) => item.mediaAlbumId == message.mediaAlbumId,
          )) {
            final albumMedia = albumMessage.media;
            final albumFileId = albumMedia?.fileId;
            if (albumMedia != null &&
                albumFileId != null &&
                seen.add(albumFileId)) {
              visible.add(albumMedia);
            }
          }
        }
      }
    }
    final sameVisibleMedia =
        _visibleMediaFileIds.length == visibleFileIds.length &&
        _visibleMediaFileIds.containsAll(visibleFileIds);
    if (!sameVisibleMedia) {
      _safeSetState(() {
        _visibleMediaFileIds
          ..clear()
          ..addAll(visibleFileIds);
      });
    }
    widget.onVisibleMediaChanged!(visible);
  }

  Widget _serviceMessageBubble(
    LocalMessageState message,
    TelegramServiceMessage service,
  ) {
    final resolver = widget.resolveServiceMessageText;
    if (resolver == null && service.text == null) {
      return const SizedBox.shrink();
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    final key =
        '${message.identity.chatId.value}:${message.identity.messageId}'
        ':$locale:${service.isCurrentUser}';
    final future = _serviceMessageTexts.putIfAbsent(
      key,
      () =>
          resolver?.call(service, locale, message.sender?.displayName) ??
          Future<String?>.value(service.text),
    );
    return FutureBuilder<String?>(
      future: future,
      builder: (context, snapshot) {
        final text = snapshot.data;
        if (text == null || text.isEmpty) return const SizedBox.shrink();
        return Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            margin: const EdgeInsets.fromLTRB(0, 8, 0, 0),
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _draftController.dispose();
    _messagesController.dispose();
    super.dispose();
  }

  void _scheduleTargetReveal() {
    final targetId = widget.initialMessageId;
    if (targetId == null || _targetRevealAttempts >= 6) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.initialMessageId != targetId) return;
      final target = widget.messages
          .where((message) => message.identity.messageId == targetId)
          .firstOrNull;
      if (target == null) {
        return;
      }
      final targetContext = _messageKeys[target.identity]?.currentContext;
      if (targetContext == null) {
        _targetRevealAttempts += 1;
        _scheduleTargetReveal();
        return;
      }
      _targetRevealAttempts = 0;
      Scrollable.ensureVisible(
        targetContext,
        alignment: .5,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  String? _replyPreviewText(LocalMessageState message) {
    final replyId = message.replyToMessageId;
    if (replyId == null) return null;
    final replied = widget.messages
        .where((item) => item.identity.messageId == replyId)
        .firstOrNull;
    if (replied == null) return '#$replyId';
    final text = replied.originalText.trim();
    return text.isEmpty ? '#$replyId' : text;
  }

  ThemeData _themeForChat(BuildContext context) {
    final base = Theme.of(context);
    final source = base.brightness == Brightness.dark
        ? widget.chatTheme?.dark
        : widget.chatTheme?.light;
    final value = source?.accentColor;
    if (value == null) return base;
    final accent = value <= 0x00FFFFFF
        ? Color(0xFF000000 | value)
        : Color(value);
    final surface = base.colorScheme.surface;
    final container = Color.lerp(surface, accent, .20) ?? accent;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: accent,
        secondary: accent,
        primaryContainer: container,
        secondaryContainer: container,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final canSend =
        widget.connectionState == TelegramConnectionState.ready &&
        widget.canSendText;
    final canSendMedia =
        widget.connectionState == TelegramConnectionState.ready &&
        widget.canSendMedia;
    final avatarPath = widget.avatarLocalPath;
    final selectedMessages = widget.messages
        .where((message) => _selectedMessages.contains(message.identity))
        .toList(growable: false);
    final pinnedMessage = widget.messages
        .where((message) => message.isPinned)
        .lastOrNull;
    final selectionMode = selectedMessages.isNotEmpty;
    final compactHeader = MediaQuery.sizeOf(context).width < 500;
    return Theme(
      data: _themeForChat(context),
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.escape && selectionMode) {
            setState(() {
              _selectedMessages.clear();
              _nonCopyableSelectedMessages.clear();
            });
            return KeyEventResult.handled;
          }
          final isCopyShortcut =
              event.logicalKey == LogicalKeyboardKey.keyC &&
              (HardwareKeyboard.instance.isControlPressed ||
                  HardwareKeyboard.instance.isMetaPressed);
          if (isCopyShortcut &&
              selectionMode &&
              selectedMessages.every(
                (message) =>
                    !_nonCopyableSelectedMessages.contains(message.identity),
              )) {
            unawaited(_copySelectedMessages(selectedMessages, l10n));
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Scaffold(
          appBar: TelegramChatHeaderCard(
            title: selectionMode
                ? Text(l10n.selectedMessagesCount(selectedMessages.length))
                : InkWell(
                    onTap: widget.onOpenChatProfile,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundImage:
                                avatarPath == null || avatarPath.isEmpty
                                ? null
                                : FileImage(File(avatarPath)),
                            child: avatarPath == null || avatarPath.isEmpty
                                ? Text(_initials(widget.title))
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (_headerStatus(context, l10n)
                                    case final status?)
                                  Text(
                                    status,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            actions: [
              if (selectionMode) ...[
                if (selectedMessages.every(
                  (message) =>
                      !_nonCopyableSelectedMessages.contains(message.identity),
                ))
                  IconButton(
                    onPressed: () =>
                        _copySelectedMessages(selectedMessages, l10n),
                    tooltip: l10n.copySelectedMessages,
                    icon: const Icon(Icons.copy_outlined),
                  ),
                if (widget.onDeleteSelectedMessages != null)
                  IconButton(
                    onPressed: () =>
                        _deleteSelectedMessages(selectedMessages, l10n),
                    tooltip: l10n.deleteSelectedMessages,
                    icon: const Icon(Icons.delete_outline),
                  ),
                if (widget.onForwardSelectedMessages != null)
                  IconButton(
                    onPressed: () => _forwardSelectedMessages(selectedMessages),
                    tooltip: l10n.forwardMessage,
                    icon: const Icon(Icons.forward_outlined),
                  ),
                IconButton(
                  onPressed: () => setState(() {
                    _selectedMessages.clear();
                    _nonCopyableSelectedMessages.clear();
                  }),
                  tooltip: l10n.cancelSelection,
                  icon: const Icon(Icons.close),
                ),
              ] else ...[
                if (widget.onCloseForumTopic != null ||
                    widget.onCloseScheduledMessages != null)
                  IconButton(
                    onPressed:
                        widget.onCloseScheduledMessages ??
                        widget.onCloseForumTopic,
                    tooltip: 'Close topic',
                    icon: const Icon(Icons.arrow_back_outlined),
                  ),
                if (widget.onStartCall != null)
                  IconButton(
                    onPressed: widget.onStartCall,
                    tooltip: widget.callLabel ?? 'Call',
                    icon: const Icon(Icons.call_outlined),
                  ),
                if (compactHeader)
                  PopupMenuButton<_ChatHeaderMenuAction>(
                    tooltip: l10n.moreChatActions,
                    onSelected: (action) {
                      switch (action) {
                        case _ChatHeaderMenuAction.settings:
                          widget.onOpenSettings?.call();
                        case _ChatHeaderMenuAction.forumTopics:
                          widget.onOpenForumTopics?.call();
                        case _ChatHeaderMenuAction.scheduledMessages:
                          widget.onOpenScheduledMessages?.call();
                      }
                    },
                    itemBuilder: (context) => [
                      if (widget.onOpenSettings != null)
                        PopupMenuItem(
                          value: _ChatHeaderMenuAction.settings,
                          child: _AttachmentMenuLabel(
                            icon: Icons.settings_outlined,
                            label: appLocalizationsOf(context).settings,
                          ),
                        ),
                      if (widget.onOpenForumTopics != null)
                        PopupMenuItem(
                          value: _ChatHeaderMenuAction.forumTopics,
                          child: _AttachmentMenuLabel(
                            icon: Icons.forum_outlined,
                            label: appLocalizationsOf(context).forumTopics,
                          ),
                        ),
                      if (widget.onOpenScheduledMessages != null)
                        PopupMenuItem(
                          value: _ChatHeaderMenuAction.scheduledMessages,
                          child: _AttachmentMenuLabel(
                            icon: Icons.schedule_outlined,
                            label: appLocalizationsOf(context)
                                .scheduledMessages,
                          ),
                        ),
                    ],
                  )
                else ...[
                  if (widget.onOpenSettings != null)
                    IconButton(
                      onPressed: widget.onOpenSettings,
                      tooltip: l10n.settings,
                      icon: const Icon(Icons.settings_outlined),
                    ),
                  if (widget.onOpenForumTopics != null)
                    IconButton(
                      onPressed: widget.onOpenForumTopics,
                      tooltip: l10n.forumTopics,
                      icon: const Icon(Icons.forum_outlined),
                    ),
                  if (widget.onOpenScheduledMessages != null)
                    IconButton(
                      onPressed: widget.onOpenScheduledMessages,
                      tooltip: l10n.scheduledMessages,
                      icon: const Icon(Icons.schedule_outlined),
                    ),
                ],
              ],
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: CustomPaint(
              key: ValueKey<Object>(widget.chatBackground),
              painter: TelegramChatBackgroundPainter(
                spec: widget.chatBackground,
                isDark: Theme.of(context).brightness == Brightness.dark,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (widget.chatBackground.imagePath case final path?)
                    IgnorePointer(
                      child: Image.file(
                        File(path),
                        fit: BoxFit.cover,
                        opacity: const AlwaysStoppedAnimation(.76),
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  Column(
                    children: [
                      if (pinnedMessage case final pinned?)
                        Material(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: InkWell(
                            onTap: () {
                              final target =
                                  _messageKeys[pinned.identity]?.currentContext;
                              if (target != null) {
                                Scrollable.ensureVisible(
                                  target,
                                  alignment: .45,
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.push_pin,
                                    size: 18,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      pinned.originalText.isEmpty
                                          ? l10n.pinMessage
                                          : pinned.originalText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (widget.historyState.phase ==
                              ChatHistoryPhase.failed &&
                          widget.messages.isNotEmpty)
                        const LinearProgressIndicator(),
                      if (widget.historyState.phase ==
                              ChatHistoryPhase.loading &&
                          widget.messages.isNotEmpty)
                        const LinearProgressIndicator(),
                      Expanded(
                        child: Stack(
                          children: [
                            if (widget.messages.isEmpty)
                              _emptyHistoryState(l10n)
                            else
                              NotificationListener<ScrollNotification>(
                                onNotification: _onScrollNotification,
                                child: ListView.builder(
                                  controller: _messagesController,
                                  reverse: true,
                                  padding: EdgeInsets.fromLTRB(
                                    12,
                                    12,
                                    12,
                                    widget.showTypingIndicator &&
                                            widget.activity ==
                                                TelegramChatActivityKind.typing
                                        ? 56
                                        : 12,
                                  ),
                                  itemCount: widget.messages.length,
                                  itemBuilder: (context, reverseIndex) {
                                    final index =
                                        widget.messages.length -
                                        reverseIndex -
                                        1;
                                    final message = widget.messages[index];
                                    final messageKey = _messageKeys.putIfAbsent(
                                      message.identity,
                                      GlobalKey.new,
                                    );
                                    final albumId = message.mediaAlbumId;
                                    if (albumId != null) {
                                      final album = widget.messages
                                          .where(
                                            (item) =>
                                                item.mediaAlbumId == albumId,
                                          )
                                          .toList(growable: false);
                                      if (album.isNotEmpty &&
                                          album.last != message) {
                                        return const SizedBox.shrink();
                                      }
                                      if (album.length > 1) {
                                        return KeyedSubtree(
                                          key: messageKey,
                                          child: _withMessageDateDivider(
                                            message: message,
                                            index: index,
                                            child: _MediaAlbumBubble(
                                              key: ValueKey(
                                                'album-${message.identity.chatId.value}-$albumId',
                                              ),
                                              messages: album,
                                              senderRole:
                                                  _senderRoles[message
                                                      .identity],
                                              selectionMode: selectionMode,
                                              onSelect: () =>
                                                  _selectMessageFromTap(
                                                    message,
                                                  ),
                                              onOpenActions: () =>
                                                  _openMessageActions(message),
                                              onDownloadMedia:
                                                  widget.onDownloadMedia,
                                              onCancelMediaDownload:
                                                  widget.onCancelMediaDownload,
                                              autoplayVideo:
                                                  widget.autoplayVideo &&
                                                  album.any(
                                                    (
                                                      item,
                                                    ) => _visibleMediaFileIds
                                                        .contains(
                                                          item.media?.fileId,
                                                        ),
                                                  ),
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                    if (message.serviceMessage
                                        case final service?) {
                                      return KeyedSubtree(
                                        key: messageKey,
                                        child: _withMessageDateDivider(
                                          message: message,
                                          index: index,
                                          child: _serviceMessageBubble(
                                            message,
                                            service,
                                          ),
                                        ),
                                      );
                                    }
                                    return KeyedSubtree(
                                      key: messageKey,
                                      child: _withMessageDateDivider(
                                        message: message,
                                        index: index,
                                        child: _MessageBubble(
                                          key: ValueKey(message.identity),
                                          message: message,
                                          senderRole:
                                              _senderRoles[message.identity],
                                          replyToText: _replyPreviewText(
                                            message,
                                          ),
                                          isSelected: _selectedMessages
                                              .contains(message.identity),
                                          selectionMode: selectionMode,
                                          onSelect: () => unawaited(
                                            _selectMessageFromTap(message),
                                          ),
                                          customEmojiPort:
                                              widget.customEmojiPort,
                                          customEmojiMediaPort:
                                              widget.customEmojiMediaPort,
                                          showSender:
                                              !message.isOutgoing &&
                                              message.sender != null &&
                                              (widget.chatKind ==
                                                      TelegramChatKind
                                                          .basicGroup ||
                                                  widget.chatKind ==
                                                      TelegramChatKind
                                                          .supergroup),
                                          onDownloadMedia:
                                              widget.onDownloadMedia,
                                          onCancelMediaDownload:
                                              widget.onCancelMediaDownload,
                                          autoplayVideo:
                                              widget.autoplayVideo &&
                                              _visibleMediaFileIds.contains(
                                                message.media?.fileId,
                                              ),
                                          onOpenMedia: widget.onOpenMedia,
                                          onOpenLocation: widget.onOpenLocation,
                                          onPayInvoice: widget.onPayInvoice,
                                          onOpenTelegramProfile:
                                              widget.onOpenTelegramProfile,
                                          onRetryMessage: widget.onRetryMessage,
                                          onToggleReaction:
                                              widget.onToggleReaction,
                                          onVotePoll: widget.onVotePoll,
                                          onInlineButton: widget.onInlineButton,
                                          onOpenActions: (position) =>
                                              _openMessageActions(
                                                message,
                                                position: position,
                                              ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            if (widget.showTypingIndicator &&
                                widget.activity ==
                                    TelegramChatActivityKind.typing)
                              const Positioned(
                                left: 16,
                                bottom: 8,
                                child: _TypingIndicatorBubble(),
                              ),
                          ],
                        ),
                      ),
                      if (widget.operationInProgress) ...[
                        const LinearProgressIndicator(),
                        if (widget.onCancelOperation != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: widget.onCancelOperation,
                              icon: const Icon(Icons.close),
                              label: Text(l10n.cancel),
                            ),
                          ),
                      ],
                      if (_replyingTo case final message?)
                        Material(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.reply),
                            title: Text(l10n.replyMessage),
                            subtitle: Text(
                              message.originalText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              onPressed: () =>
                                  setState(() => _replyingTo = null),
                              tooltip: l10n.cancel,
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                      if (!selectionMode &&
                          (widget.sendRestricted ||
                              widget.footerState ==
                                  TelegramChatFooterState.restricted))
                        const _SendRestrictedBar()
                      else if (!selectionMode &&
                          widget.footerState == TelegramChatFooterState.loading)
                        const _SendCapabilityLoadingBar()
                      else if (!selectionMode &&
                          widget.footerState ==
                              TelegramChatFooterState.composer)
                        _Composer(
                          controller: _draftController,
                          canSend: canSend,
                          canSendMedia: canSendMedia,
                          canSendVoiceTranslation:
                              canSend && widget.onStartVoiceTranslation != null,
                          canSendVoiceNote:
                              widget.connectionState ==
                                  TelegramConnectionState.ready &&
                              widget.canSendVoiceNote,
                          isVoiceTranslationRecording:
                              widget.voiceTranslationRecording,
                          onSendText: _submitText,
                          onScheduleText: widget.onScheduleText == null
                              ? null
                              : (scheduleAt) => widget.onScheduleText!(
                                  _draftController.text,
                                  scheduleAt,
                                ),
                          onSendWhenOnlineText: widget.onSendWhenOnlineText,
                          onSendSilentlyText: widget.onSendSilentlyText,
                          onDraftChanged: widget.onDraftChanged,
                          onTranslateDraft: widget.onTranslateDraft,
                          onStartVoiceTranslation:
                              widget.onStartVoiceTranslation,
                          onFinishVoiceTranslation:
                              widget.onFinishVoiceTranslation,
                          onCancelVoiceTranslation:
                              widget.onCancelVoiceTranslation,
                          onSendVoiceNote: widget.onSendVoiceNote,
                          onSendMedia: widget.onSendMedia,
                          onCaptureMedia: widget.onCaptureMedia,
                          onSendContact: widget.onSendContact,
                          onSendLocation: widget.onSendLocation,
                          onCreatePoll: widget.onCreatePoll,
                          onOpenStickerPicker: widget.onOpenStickerPicker,
                          onTranslateAndSend:
                              widget.onTranslateAndSend == null ||
                                  _replyingTo != null
                              ? null
                              : _translateAndSend,
                          sendTranslationsDirectly:
                              widget.sendTranslationsDirectly &&
                              _replyingTo == null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _toggleMessageSelection(
    LocalMessageState message, {
    required bool canCopy,
  }) {
    setState(() {
      if (!_selectedMessages.add(message.identity)) {
        _selectedMessages.remove(message.identity);
        _nonCopyableSelectedMessages.remove(message.identity);
      } else if (!canCopy) {
        _nonCopyableSelectedMessages.add(message.identity);
      }
    });
  }

  Future<void> _selectMessageFromTap(LocalMessageState message) async {
    if (_selectedMessages.contains(message.identity)) {
      _toggleMessageSelection(message, canCopy: true);
      return;
    }
    var canCopy = true;
    final loadCapabilities = widget.loadMessageCapabilities;
    if (loadCapabilities != null && message.identity.messageId > 0) {
      try {
        canCopy = (await loadCapabilities(message)).canCopy;
      } on Object {
        canCopy = false;
      }
    }
    if (mounted) _toggleMessageSelection(message, canCopy: canCopy);
  }

  Future<void> _copySelectedMessages(
    List<LocalMessageState> messages,
    AppLocalizations l10n,
  ) async {
    final loadCapabilities = widget.loadMessageCapabilities;
    if (loadCapabilities != null) {
      try {
        for (final message in messages) {
          if (message.identity.messageId <= 0) continue;
          if (!(await loadCapabilities(message)).canCopy) return;
        }
      } on Object {
        return;
      }
    }
    final text = messages
        .map((message) => message.originalText)
        .where((text) => text.isNotEmpty)
        .join('\n');
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() {
      _selectedMessages.clear();
      _nonCopyableSelectedMessages.clear();
    });
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.copySelectedMessages)));
  }

  Future<void> _deleteSelectedMessages(
    List<LocalMessageState> messages,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteSelectedMessagesPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteSelectedMessages),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final callback = widget.onDeleteSelectedMessages;
    if (callback == null) return;
    await callback(messages);
    if (!mounted) return;
    setState(() {
      _selectedMessages.clear();
      _nonCopyableSelectedMessages.clear();
    });
  }

  Future<void> _forwardSelectedMessages(
    List<LocalMessageState> messages,
  ) async {
    final callback = widget.onForwardSelectedMessages;
    if (callback == null) return;
    await callback(messages);
    if (!mounted) return;
    setState(() {
      _selectedMessages.clear();
      _nonCopyableSelectedMessages.clear();
    });
  }

  Widget _withMessageDateDivider({
    required LocalMessageState message,
    required int index,
    required Widget child,
  }) {
    final currentDate = _messageLocalDate(message);
    final olderDate = index == 0
        ? null
        : _messageLocalDate(widget.messages[index - 1]);
    final startsDay =
        currentDate != null &&
        (olderDate == null || !_sameCalendarDay(currentDate, olderDate));
    if (!startsDay) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                MaterialLocalizations.of(context).formatMediumDate(currentDate),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
        ),
      ],
    );
  }

  DateTime? _messageLocalDate(LocalMessageState message) {
    final seconds = message.dateUnixSeconds;
    return seconds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(seconds * 1000).toLocal();
  }

  static bool _sameCalendarDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  Widget _emptyHistoryState(AppLocalizations l10n) =>
      switch (widget.historyState.phase) {
        ChatHistoryPhase.notStarted || ChatHistoryPhase.loading => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(l10n.loadingChatHistory),
            ],
          ),
        ),
        ChatHistoryPhase.failed => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.chatHistoryLoadFailed),
              if (widget.onRetryHistory != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: widget.onRetryHistory,
                  child: Text(l10n.retry),
                ),
              ],
            ],
          ),
        ),
        ChatHistoryPhase.loaded => _EmptyChatGreetingCard(
          description: l10n.noMessagesHint,
          sticker: widget.emptyGreetingSticker,
          onTap: widget.onSendGreetingSticker,
        ),
      };

  static String _connectionLabel(
    TelegramConnectionState state,
    AppLocalizations l10n,
  ) => switch (state) {
    TelegramConnectionState.ready => '',
    TelegramConnectionState.connecting => l10n.telegramConnecting,
    TelegramConnectionState.offline => l10n.telegramOffline,
    TelegramConnectionState.closed => l10n.telegramDisconnected,
  };

  String? _headerStatus(BuildContext context, AppLocalizations l10n) {
    if (widget.connectionState != TelegramConnectionState.ready) {
      return _connectionLabel(widget.connectionState, l10n);
    }
    if (widget.showTypingIndicator &&
        widget.activity == TelegramChatActivityKind.typing) {
      return l10n.activityTyping;
    }
    if (widget.activity == TelegramChatActivityKind.recordingVoiceNote) {
      return l10n.activityRecordingVoiceNote;
    }
    if (widget.chatKind != TelegramChatKind.privateChat) {
      final count = widget.memberCount;
      return count == null || count < 0 ? null : l10n.groupMemberCount(count);
    }
    final presence = widget.presence;
    if (presence == null) return null;
    return switch (presence.kind) {
      TelegramUserPresenceKind.online => l10n.presenceOnline,
      TelegramUserPresenceKind.recently => l10n.presenceRecently,
      TelegramUserPresenceKind.lastWeek => l10n.presenceLastWeek,
      TelegramUserPresenceKind.lastMonth => l10n.presenceLastMonth,
      TelegramUserPresenceKind.empty => null,
      TelegramUserPresenceKind.offline => _offlinePresenceLabel(
        context,
        l10n,
        presence.lastSeenUnixSeconds,
      ),
    };
  }

  static String _initials(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part.substring(0, 1).toUpperCase())
      .join();

  String? _offlinePresenceLabel(
    BuildContext context,
    AppLocalizations l10n,
    int? unixSeconds,
  ) {
    if (unixSeconds == null || unixSeconds <= 0) return l10n.presenceOffline;
    final lastSeen = DateTime.fromMillisecondsSinceEpoch(
      unixSeconds * 1000,
      isUtc: true,
    ).toLocal();
    final now = DateTime.now();
    if (lastSeen.year == now.year &&
        lastSeen.month == now.month &&
        lastSeen.day == now.day) {
      final time = MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(lastSeen));
      return l10n.presenceLastSeenAt(time);
    }
    return l10n.presenceLastSeenAt(
      MaterialLocalizations.of(context).formatMediumDate(lastSeen),
    );
  }

  Future<void> _translateAndSend(String text) async {
    final callback = widget.onTranslateAndSend;
    if (callback == null || text.trim().isEmpty) return;
    final sentOrUncertain = await callback(text);
    if (sentOrUncertain && _draftController.text == text) {
      _draftController.clear();
    }
  }

  void _submitText(String text) {
    final reply = _replyingTo;
    if (reply != null &&
        text.trim() == '/translate' &&
        !reply.isOutgoing &&
        widget.onTranslateMessage != null) {
      widget.onTranslateMessage!(reply);
      setState(() => _replyingTo = null);
      return;
    }
    if (reply != null && widget.onReplyText != null) {
      widget.onReplyText!(text, reply);
      setState(() => _replyingTo = null);
      return;
    }
    widget.onSendText?.call(text);
  }

  Future<void> _openMessageActions(
    LocalMessageState message, {
    Offset? position,
  }) async {
    TelegramMessageCapabilities? capabilities;
    final loadCapabilities = widget.loadMessageCapabilities;
    if (loadCapabilities != null && message.identity.messageId <= 0) {
      capabilities = const TelegramMessageCapabilities(
        canReply: false,
        canCopy: true,
        canEdit: false,
        canForward: false,
        canDeleteForSelf: false,
        canDeleteForEveryone: false,
      );
    } else if (loadCapabilities != null) {
      try {
        capabilities = await loadCapabilities(message);
      } on Object {
        capabilities = const TelegramMessageCapabilities(
          canReply: false,
          canCopy: false,
          canEdit: false,
          canForward: false,
          canDeleteForSelf: false,
          canDeleteForEveryone: false,
        );
      }
      if (!mounted) return;
    }
    final l10n = appLocalizationsOf(context);
    final actions = <({IconData icon, String label, _MessageAction action})>[
      (
        icon: Icons.check_circle_outline,
        label: l10n.selectMessage,
        action: _MessageAction.select,
      ),
      if (widget.onReplyText != null && (capabilities?.canReply ?? true))
        (
          icon: Icons.reply,
          label: l10n.replyMessage,
          action: _MessageAction.reply,
        ),
      if (widget.loadAvailableReactions != null &&
          widget.onToggleReaction != null)
        (
          icon: Icons.add_reaction_outlined,
          label: l10n.reactMessage,
          action: _MessageAction.react,
        ),
      if (!message.isOutgoing &&
          message.originalText.trim().isNotEmpty &&
          widget.onTranslateMessage != null &&
          (capabilities?.canCopy ?? true))
        (
          icon: Icons.translate,
          label: l10n.translateMessage,
          action: _MessageAction.translate,
        ),
      if (capabilities?.canCopy ?? true)
        (
          icon: Icons.copy_outlined,
          label: l10n.copyMessage,
          action: _MessageAction.copy,
        ),
      if (widget.onPinMessage != null &&
          ((capabilities?.canPin ?? false) ||
              (capabilities?.canUnpin ?? false)))
        (
          icon: Icons.push_pin_outlined,
          label: (capabilities?.canUnpin ?? false)
              ? l10n.unpinMessage
              : l10n.pinMessage,
          action: _MessageAction.pin,
        ),
      if (message.isOutgoing &&
          widget.onEditMessage != null &&
          (capabilities?.canEdit ?? true))
        (
          icon: Icons.edit_outlined,
          label: l10n.editMessage,
          action: _MessageAction.edit,
        ),
      if (widget.onForwardMessage != null && (capabilities?.canForward ?? true))
        (
          icon: Icons.forward,
          label: l10n.forwardMessage,
          action: _MessageAction.forward,
        ),
      if (widget.onDeleteMessage != null &&
          ((capabilities?.canDeleteForSelf ?? true) ||
              (capabilities?.canDeleteForEveryone ?? true)))
        (
          icon: Icons.delete_outline,
          label: l10n.deleteMessage,
          action: _MessageAction.delete,
        ),
    ];
    if (actions.isEmpty) return;
    final action = position == null
        ? await showModalBottomSheet<_MessageAction>(
            context: context,
            builder: (context) => SafeArea(
              child: Wrap(
                children: [
                  for (final item in actions)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () => Navigator.of(context).pop(item.action),
                    ),
                ],
              ),
            ),
          )
        : await showMenu<_MessageAction>(
            context: context,
            position: RelativeRect.fromLTRB(
              position.dx,
              position.dy,
              MediaQuery.sizeOf(context).width - position.dx,
              MediaQuery.sizeOf(context).height - position.dy,
            ),
            items: [
              for (final item in actions)
                PopupMenuItem<_MessageAction>(
                  value: item.action,
                  child: Row(
                    children: [
                      Icon(item.icon, size: 20),
                      const SizedBox(width: 12),
                      Text(item.label),
                    ],
                  ),
                ),
            ],
          );
    if (!mounted || action == null) return;
    switch (action) {
      case _MessageAction.select:
        _toggleMessageSelection(
          message,
          canCopy: capabilities?.canCopy ?? true,
        );
      case _MessageAction.reply:
        setState(() => _replyingTo = message);
      case _MessageAction.react:
        await _openReactionPicker(message);
      case _MessageAction.translate:
        widget.onTranslateMessage?.call(message);
      case _MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: message.originalText));
        if (mounted) {
          final messenger = ScaffoldMessenger.of(context);
          final compact = MediaQuery.sizeOf(context).width < 400;
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.copyMessage),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                width: compact ? null : 360,
                margin: compact
                    ? const EdgeInsets.fromLTRB(24, 0, 24, 16)
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
        }
      case _MessageAction.pin:
        final pinned = capabilities?.canUnpin ?? false;
        await widget.onPinMessage?.call(message, !pinned);
      case _MessageAction.edit:
        widget.onEditMessage?.call(message);
      case _MessageAction.forward:
        widget.onForwardMessage?.call(message);
      case _MessageAction.delete:
        widget.onDeleteMessage?.call(message);
    }
  }

  Future<void> _openReactionPicker(LocalMessageState message) async {
    final load = widget.loadAvailableReactions;
    final toggle = widget.onToggleReaction;
    if (load == null || toggle == null) return;
    final available = await load();
    if (!mounted || available.isEmpty) return;
    if (available.isEmpty) return;
    final selected = await showModalBottomSheet<TelegramAvailableReaction>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final reaction in available)
                ActionChip(
                  avatar:
                      reaction.kind == TelegramMessageReactionKind.customEmoji
                      ? const Icon(Icons.auto_awesome, size: 18)
                      : null,
                  label: Text(
                    reaction.kind == TelegramMessageReactionKind.customEmoji
                        ? 'Custom ${reaction.value}'
                        : reaction.value,
                    style: TextStyle(
                      fontSize:
                          reaction.kind == TelegramMessageReactionKind.emoji
                          ? 22
                          : 14,
                    ),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(reaction),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    final current = message.reactions.where(
      (reaction) =>
          reaction.kind == selected.kind && reaction.value == selected.value,
    );
    await toggle(message, selected, current.isEmpty || !current.first.isChosen);
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  const _TypingIndicatorBubble();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = appLocalizationsOf(context).activityTyping;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: .16),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}

enum _MessageAction {
  select,
  reply,
  react,
  translate,
  copy,
  pin,
  edit,
  forward,
  delete,
}

class _MediaAlbumBubble extends StatelessWidget {
  const _MediaAlbumBubble({
    super.key,
    required this.messages,
    required this.selectionMode,
    required this.onSelect,
    required this.onOpenActions,
    this.onDownloadMedia,
    this.onCancelMediaDownload,
    required this.autoplayVideo,
    this.senderRole,
  });

  final List<LocalMessageState> messages;
  final bool selectionMode;
  final VoidCallback onSelect;
  final VoidCallback onOpenActions;
  final ValueChanged<TelegramMediaAttachment>? onDownloadMedia;
  final ValueChanged<int>? onCancelMediaDownload;
  final bool autoplayVideo;
  final TelegramChatMemberInfo? senderRole;

  @override
  Widget build(BuildContext context) {
    final outgoing = messages.every((message) => message.isOutgoing);
    final sender = messages.first.sender;
    final media = messages
        .map((message) => message.media)
        .whereType<TelegramMediaAttachment>()
        .toList(growable: false);
    final caption = messages
        .map((message) => message.originalText)
        .firstWhere((text) => text.isNotEmpty, orElse: () => '');
    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: selectionMode ? onSelect : null,
        onLongPress: selectionMode ? null : onOpenActions,
        onSecondaryTap: onOpenActions,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: outgoing
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(outgoing ? 16 : 4),
              bottomRight: Radius.circular(outgoing ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sender != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(7, 2, 7, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 11,
                        backgroundImage:
                            sender.avatarLocalPath == null ||
                                sender.avatarLocalPath!.isEmpty
                            ? null
                            : FileImage(File(sender.avatarLocalPath!)),
                        onBackgroundImageError:
                            sender.avatarLocalPath == null ||
                                sender.avatarLocalPath!.isEmpty
                            ? null
                            : (_, _) {},
                        child:
                            sender.avatarLocalPath == null ||
                                sender.avatarLocalPath!.isEmpty
                            ? const Icon(Icons.person, size: 14)
                            : null,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          sender.displayName ?? '#${sender.id}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (senderRole case final role?) ...[
                        const SizedBox(width: 6),
                        _SenderRoleBadge(info: role),
                      ],
                    ],
                  ),
                ),
              Wrap(
                spacing: 3,
                runSpacing: 3,
                children: [
                  for (final attachment in media)
                    SizedBox(
                      width: media.length == 2 ? 176 : 116,
                      height: media.length == 2 ? 176 : 116,
                      child: _albumTile(context, attachment),
                    ),
                ],
              ),
              if (caption.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(7, 6, 7, 4),
                  child: TelegramFormattedText(text: caption),
                ),
              if (outgoing)
                Align(
                  alignment: Alignment.centerRight,
                  child: Icon(
                    _MessageBubble._statusIcon(messages.last.status),
                    size: 15,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _albumTile(BuildContext context, TelegramMediaAttachment attachment) {
    final path = attachment.localPath ?? attachment.thumbnailLocalPath;
    final isVideo = attachment.kind == TelegramMediaKind.video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: InkWell(
          onTap: () => _openAttachment(context, attachment),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (path != null)
                Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(Icons.broken_image_outlined, size: 32),
                  ),
                )
              else
                const Center(child: Icon(Icons.photo_outlined, size: 32)),
              if (isVideo)
                Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    size: 42,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              if (attachment.isDownloading)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: LinearProgressIndicator(
                    value: attachment.downloadProgressPercent == null
                        ? null
                        : attachment.downloadProgressPercent! / 100,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAttachment(
    BuildContext context,
    TelegramMediaAttachment attachment,
  ) async {
    if (attachment.isDownloading && attachment.fileId != null) {
      onCancelMediaDownload?.call(attachment.fileId!);
      return;
    }
    if (attachment.localPath case final path?) {
      await showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: attachment.kind == TelegramMediaKind.video
              ? InlineVideoPlayer(path: path, autoplay: autoplayVideo)
              : InteractiveViewer(
                  child: Image.file(
                    File(path),
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 320,
                      height: 240,
                      child: Center(child: Icon(Icons.broken_image_outlined)),
                    ),
                  ),
                ),
        ),
      );
      return;
    }
    onDownloadMedia?.call(attachment);
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.isSelected,
    required this.selectionMode,
    required this.onSelect,
    this.showSender = false,
    required this.onOpenActions,
    this.replyToText,
    this.customEmojiPort,
    this.customEmojiMediaPort,
    this.onDownloadMedia,
    this.onCancelMediaDownload,
    this.onOpenMedia,
    this.onOpenLocation,
    this.onPayInvoice,
    this.autoplayVideo = true,
    this.senderRole,
    this.onOpenTelegramProfile,
    this.onRetryMessage,
    this.onToggleReaction,
    this.onVotePoll,
    this.onInlineButton,
  });

  final LocalMessageState message;
  final bool isSelected;
  final bool selectionMode;
  final VoidCallback onSelect;
  final bool showSender;
  final String? replyToText;
  final TelegramStickerPort? customEmojiPort;
  final TelegramMediaPort? customEmojiMediaPort;
  final ValueChanged<Offset?> onOpenActions;
  final ValueChanged<TelegramMediaAttachment>? onDownloadMedia;
  final ValueChanged<int>? onCancelMediaDownload;
  final ValueChanged<String>? onOpenMedia;
  final ValueChanged<TelegramMediaAttachment>? onOpenLocation;
  final ValueChanged<LocalMessageState>? onPayInvoice;
  final bool autoplayVideo;
  final TelegramChatMemberInfo? senderRole;
  final Future<void> Function({int? userId, String? username})?
  onOpenTelegramProfile;
  final ValueChanged<LocalMessageState>? onRetryMessage;
  final Future<void> Function(
    LocalMessageState message,
    TelegramAvailableReaction reaction,
    bool selected,
  )?
  onToggleReaction;
  final Future<void> Function(LocalMessageState message, List<int> optionIds)?
  onVotePoll;
  final Future<void> Function(
    LocalMessageState message,
    TelegramInlineButton button,
  )?
  onInlineButton;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final colors = Theme.of(context).colorScheme;
    final translated = message.translatedText;
    final sender = message.sender;
    final media = message.media;
    final groupIncomingSender =
        !message.isOutgoing && showSender && sender != null;
    final isBareMedia =
        media != null &&
        message.originalText.isEmpty &&
        translated == null &&
        !isSelected;
    final availableWidth = MediaQuery.sizeOf(context).width;
    final maxBubbleWidth = media == null
        ? (availableWidth * .72).clamp(240.0, 480.0).toDouble()
        : (availableWidth * .72).clamp(280.0, 420.0).toDouble();
    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: GestureDetector(
        onTap: selectionMode ? onSelect : null,
        onLongPress: selectionMode ? null : () => onOpenActions(null),
        onSecondaryTapDown: (details) => onOpenActions(details.globalPosition),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (groupIncomingSender) ...[
              Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 4),
                child: CircleAvatar(
                  radius: 15,
                  backgroundImage:
                      sender.avatarLocalPath == null ||
                          sender.avatarLocalPath!.isEmpty
                      ? null
                      : FileImage(File(sender.avatarLocalPath!)),
                  child:
                      sender.avatarLocalPath == null ||
                          sender.avatarLocalPath!.isEmpty
                      ? const Icon(Icons.person, size: 15)
                      : null,
                ),
              ),
            ],
            TelegramMessageBubbleSurface(
              constraints: BoxConstraints(maxWidth: maxBubbleWidth),
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: isBareMedia
                  ? EdgeInsets.zero
                  : const EdgeInsets.fromLTRB(12, 9, 12, 7),
              isOutgoing: message.isOutgoing,
              isSelected: isSelected,
              isBareMedia: isBareMedia,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (replyToText case final preview?)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (message.messageThreadId case final threadId?
                      when threadId > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        'Topic #$threadId',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (!message.isOutgoing && showSender && sender != null)
                    InkWell(
                      onTap:
                          sender.kind == TelegramSenderKind.user &&
                              onOpenTelegramProfile != null
                          ? () => unawaited(
                              onOpenTelegramProfile!(userId: sender.id),
                            )
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                sender.displayName ?? '#${sender.id}',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (senderRole case final role?) ...[
                              const SizedBox(width: 6),
                              _SenderRoleBadge(info: role),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (media != null)
                    _MediaMessageContent(
                      attachment: media,
                      label: _mediaLabel(media.kind, l10n),
                      onDownload:
                          media.localPath == null &&
                              media.fileId != null &&
                              !media.isDownloading
                          ? () => onDownloadMedia?.call(media)
                          : null,
                      onCancelDownload:
                          media.isDownloading &&
                              media.fileId != null &&
                              onCancelMediaDownload != null
                          ? () => onCancelMediaDownload!(media.fileId!)
                          : null,
                      onOpen: media.localPath == null
                          ? null
                          : () => onOpenMedia?.call(media.localPath!),
                      onOpenLocation: media.kind == TelegramMediaKind.location
                          ? () => onOpenLocation?.call(media)
                          : null,
                      onPayInvoice: media.invoiceTitle == null
                          ? null
                          : () => onPayInvoice?.call(message),
                      isDownloading: media.isDownloading,
                      autoplayVideo: autoplayVideo,
                    ),
                  if (message.poll != null)
                    _PollMessageContent(
                      poll: message.poll!,
                      onVote: onVotePoll == null
                          ? null
                          : (optionIds) => onVotePoll!(message, optionIds),
                    ),
                  if (message.replyMarkup case final markup?)
                    _InlineKeyboard(
                      markup: markup,
                      onPressed: onInlineButton == null
                          ? null
                          : (button) => onInlineButton!(message, button),
                    ),
                  if (message.unsupportedContentType != null)
                    Text(l10n.unsupportedTelegramContent),
                  if (message.originalText.isNotEmpty)
                    TelegramFormattedText(
                      text: message.originalText,
                      entities: message.entities,
                      selectable: !selectionMode,
                      onOpenTelegramProfile: onOpenTelegramProfile,
                      customEmojiPort: customEmojiPort,
                      customEmojiMediaPort: customEmojiMediaPort,
                    ),
                  if (translated != null) ...[
                    const Divider(height: 16),
                    Text(
                      translated,
                      key: ValueKey('${message.identity.hashCode}-translation'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                  if (message.translationPhase ==
                      LocalTranslationPhase.translating)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  if (message.reactions.isNotEmpty && onToggleReaction != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final reaction in message.reactions)
                            ActionChip(
                              avatar:
                                  reaction.kind ==
                                      TelegramMessageReactionKind.customEmoji
                                  ? const Icon(Icons.auto_awesome, size: 16)
                                  : null,
                              label: Text(
                                reaction.kind ==
                                        TelegramMessageReactionKind.customEmoji
                                    ? 'Custom ${reaction.totalCount}'
                                    : '${reaction.value} ${reaction.totalCount}',
                              ),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: reaction.isChosen
                                  ? Theme.of(context)
                                        .colorScheme
                                        .secondaryContainer
                                  : null,
                              onPressed: () => onToggleReaction!(
                                message,
                                TelegramAvailableReaction(
                                  kind: reaction.kind,
                                  value: reaction.value,
                                ),
                                !reaction.isChosen,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (message.dateUnixSeconds case final date?)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatMessageTime(context, date),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                          if (message.isPinned) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.push_pin,
                              size: 14,
                              semanticLabel: l10n.pinMessage,
                            ),
                          ],
                          if (message.isOutgoing) ...[
                            const SizedBox(width: 4),
                            if (message.status ==
                                    TelegramMessageStatus.failed &&
                                message.canRetry &&
                                onRetryMessage != null)
                              TextButton.icon(
                                onPressed: () => onRetryMessage!(message),
                                icon: const Icon(Icons.refresh, size: 16),
                                label: Text(l10n.retry),
                              )
                            else
                              Icon(
                                _statusIcon(message.status),
                                size: 16,
                                semanticLabel: _statusLabel(
                                  message.status,
                                  l10n,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  if (message.isOutgoing)
                    if (message.dateUnixSeconds == null)
                      Align(
                        alignment: Alignment.centerRight,
                        child:
                            message.status == TelegramMessageStatus.failed &&
                                message.canRetry &&
                                onRetryMessage != null
                            ? TextButton.icon(
                                onPressed: () => onRetryMessage!(message),
                                icon: const Icon(Icons.refresh, size: 16),
                                label: Text(l10n.retry),
                              )
                            : Icon(
                                _statusIcon(message.status),
                                size: 16,
                                semanticLabel: _statusLabel(
                                  message.status,
                                  l10n,
                                ),
                              ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _statusIcon(TelegramMessageStatus status) => switch (status) {
    TelegramMessageStatus.sending => Icons.schedule,
    TelegramMessageStatus.sent => Icons.check,
    TelegramMessageStatus.failed => Icons.error_outline,
    TelegramMessageStatus.read => Icons.done_all,
  };

  static String _formatMessageTime(BuildContext context, int unixSeconds) {
    final date = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000);
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  static String _statusLabel(
    TelegramMessageStatus status,
    AppLocalizations l10n,
  ) => switch (status) {
    TelegramMessageStatus.sending => l10n.messageStatusSending,
    TelegramMessageStatus.sent => l10n.messageStatusSent,
    TelegramMessageStatus.failed => l10n.messageStatusFailed,
    TelegramMessageStatus.read => l10n.messageStatusRead,
  };

  static String _mediaLabel(TelegramMediaKind kind, AppLocalizations l10n) =>
      switch (kind) {
        TelegramMediaKind.photo => l10n.mediaPhoto,
        TelegramMediaKind.video => l10n.mediaVideo,
        TelegramMediaKind.document => l10n.mediaFile,
        TelegramMediaKind.audio => l10n.mediaAudio,
        TelegramMediaKind.voiceNote => l10n.mediaVoiceMessage,
        TelegramMediaKind.animation => l10n.mediaAnimation,
        TelegramMediaKind.sticker => 'Sticker',
        TelegramMediaKind.contact => 'Contact',
        TelegramMediaKind.location => 'Location',
      };
}

final class _SenderRoleBadge extends StatelessWidget {
  const _SenderRoleBadge({required this.info});

  final TelegramChatMemberInfo info;

  @override
  Widget build(BuildContext context) {
    final label =
        info.customTitle ??
        switch (info.role) {
          TelegramChatMemberRole.owner => 'Owner',
          TelegramChatMemberRole.administrator => 'Admin',
          TelegramChatMemberRole.member => 'Member',
          TelegramChatMemberRole.restricted => 'Restricted',
          TelegramChatMemberRole.left => 'Left',
          TelegramChatMemberRole.banned => 'Banned',
          TelegramChatMemberRole.unknown => null,
        };
    if (label == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

final class _PollMessageContent extends StatelessWidget {
  const _PollMessageContent({required this.poll, required this.onVote});

  final TelegramPoll poll;
  final ValueChanged<List<int>>? onVote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            poll.question,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (var index = 0; index < poll.options.length; index++)
            _PollOptionRow(
              option: poll.options[index],
              showResults: poll.canSeeResults || poll.isClosed,
              accent: colors.primary,
              onTap: onVote == null || poll.isClosed
                  ? null
                  : () {
                      if (poll.allowsMultipleAnswers) {
                        final selected = poll.options
                            .asMap()
                            .entries
                            .where((entry) => entry.value.isChosen)
                            .map((entry) => entry.key)
                            .toSet();
                        if (!selected.add(index)) selected.remove(index);
                        onVote!(selected.toList()..sort());
                      } else {
                        onVote!([index]);
                      }
                    },
            ),
          const SizedBox(height: 4),
          Text(
            poll.isClosed
                ? 'Poll closed · ${poll.totalVoterCount} votes'
                : '${poll.totalVoterCount} votes',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (poll.explanation case final explanation?) ...[
            const SizedBox(height: 4),
            Text(explanation, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

final class _PollOptionRow extends StatelessWidget {
  const _PollOptionRow({
    required this.option,
    required this.showResults,
    required this.accent,
    required this.onTap,
  });

  final TelegramPollOption option;
  final bool showResults;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final progress = (option.votePercentage / 100).clamp(0.0, 1.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  option.isChosen
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 19,
                  color: option.isChosen ? accent : null,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(option.text)),
                if (showResults) Text('${option.votePercentage}%'),
              ],
            ),
            if (showResults)
              Padding(
                padding: const EdgeInsets.only(left: 27, top: 3),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                  color: accent,
                  backgroundColor: accent.withValues(alpha: .14),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final class _InlineKeyboard extends StatelessWidget {
  const _InlineKeyboard({required this.markup, required this.onPressed});

  final TelegramReplyMarkup markup;
  final ValueChanged<TelegramInlineButton>? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in markup.rows)
          Row(
            children: [
              for (final button in row)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4, bottom: 4),
                    child: OutlinedButton(
                      onPressed: onPressed == null
                          ? null
                          : () => onPressed!(button),
                      child: Text(button.text, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class _MediaMessageContent extends StatelessWidget {
  const _MediaMessageContent({
    required this.attachment,
    required this.label,
    this.onDownload,
    this.onOpen,
    this.onCancelDownload,
    this.isDownloading = false,
    required this.autoplayVideo,
    this.onOpenLocation,
    this.onPayInvoice,
  });

  final TelegramMediaAttachment attachment;
  final String label;
  final VoidCallback? onDownload;
  final VoidCallback? onOpen;
  final VoidCallback? onCancelDownload;
  final bool isDownloading;
  final bool autoplayVideo;
  final VoidCallback? onOpenLocation;
  final VoidCallback? onPayInvoice;

  double get _mediaAspectRatio {
    final width = attachment.width;
    final height = attachment.height;
    if (width == null || height == null || width <= 0 || height <= 0) {
      return 16 / 10;
    }
    return (width / height).clamp(0.35, 2.5).toDouble();
  }

  ({double height, double width}) get _mediaDimensions {
    final ratio = _mediaAspectRatio;
    var width = 420.0;
    var height = width / ratio;
    if (height > 420) {
      height = 420;
      width = height * ratio;
    } else if (height < 180) {
      height = 180;
      width = height * ratio;
    }
    return (width: width, height: height);
  }

  @override
  Widget build(BuildContext context) {
    if (attachment.invoiceTitle != null) {
      return _buildInvoice(context);
    }
    if (attachment.webPageUrl != null) {
      return _buildWebPagePreview(context);
    }
    if (attachment.paidMediaCount != null) {
      return _buildPaidMedia(context);
    }
    if (attachment.kind == TelegramMediaKind.sticker) {
      final path = attachment.localPath;
      if (path != null) {
        return InkWell(
          onTap: onOpen ?? onDownload,
          child: Image.file(
            File(path),
            width: 180,
            height: 180,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _mediaPlaceholder(
              context,
              icon: Icons.sticky_note_2_outlined,
              actionLabel: label,
              onPressed: onDownload,
            ),
          ),
        );
      }
    }
    if (attachment.kind == TelegramMediaKind.photo) {
      return _buildPhoto(context);
    }
    if (attachment.kind == TelegramMediaKind.video) {
      return _buildVideo(context);
    }
    final audioPath = attachment.localPath;
    if (attachment.kind == TelegramMediaKind.voiceNote && audioPath == null) {
      return _buildVoiceNoteDownload(context);
    }
    if ((attachment.kind == TelegramMediaKind.audio ||
            attachment.kind == TelegramMediaKind.voiceNote) &&
        audioPath != null) {
      return InlineAudioPlayer(path: audioPath);
    }
    if (attachment.kind == TelegramMediaKind.contact) {
      return _buildContact(context);
    }
    if (attachment.kind == TelegramMediaKind.location) {
      return _buildLocation(context);
    }

    final details = <String>[
      ?attachment.contactName,
      ?attachment.contactPhoneNumber,
      if (attachment.kind == TelegramMediaKind.location &&
          attachment.latitude != null &&
          attachment.longitude != null)
        '${attachment.latitude}, ${attachment.longitude}',
      ?attachment.fileName,
      if (attachment.fileSize case final size?) _formatBytes(size),
      if (attachment.durationSeconds case final seconds?) '${seconds}s',
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 340),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_mediaIcon(attachment.kind), size: 28),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: Theme.of(context).textTheme.titleSmall),
                if (details.isNotEmpty)
                  Text(
                    details.join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (isDownloading) ...[
                  LinearProgressIndicator(
                    value: attachment.downloadProgressPercent == null
                        ? null
                        : attachment.downloadProgressPercent! / 100,
                  ),
                  Text(
                    '${appLocalizationsOf(context).downloadingMedia}'
                    '${attachment.downloadProgressPercent == null ? '' : ' · ${attachment.downloadProgressPercent}%'}',
                  ),
                  if (onCancelDownload != null)
                    TextButton.icon(
                      onPressed: onCancelDownload,
                      icon: const Icon(Icons.close),
                      label: Text(appLocalizationsOf(context).cancel),
                    ),
                ] else if (attachment.isUploading) ...[
                  LinearProgressIndicator(
                    value: attachment.uploadProgressPercent == null
                        ? null
                        : attachment.uploadProgressPercent! / 100,
                  ),
                  Text(
                    '${appLocalizationsOf(context).uploadingMedia}'
                    '${attachment.uploadProgressPercent == null ? '' : ' · ${attachment.uploadProgressPercent}%'}',
                  ),
                ] else if (onDownload != null || onOpen != null)
                  TextButton.icon(
                    onPressed: onOpen ?? onDownload,
                    icon: Icon(
                      onOpen != null ? Icons.open_in_new : Icons.download,
                    ),
                    label: Text(
                      onOpen != null
                          ? appLocalizationsOf(context).openMedia
                          : appLocalizationsOf(context).downloadMedia,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceNoteDownload(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final duration = attachment.durationSeconds;
    final size = attachment.fileSize == null
        ? null
        : _formatBytes(attachment.fileSize!);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            onPressed: onDownload,
            style: IconButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              fixedSize: const Size.square(46),
            ),
            tooltip: appLocalizationsOf(context).downloadMedia,
            icon: const Icon(Icons.arrow_downward_rounded),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 20,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _VoiceNoteWaveformPainter(
                      color: colors.primary.withValues(alpha: .72),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    ?size,
                    if (duration != null) _formatDuration(duration),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.translate_outlined, color: colors.primary, size: 20),
        ],
      ),
    );
  }

  Widget _buildWebPagePreview(BuildContext context) {
    final url = Uri.tryParse(attachment.webPageUrl!);
    final imagePath = attachment.thumbnailLocalPath;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 260, maxWidth: 420),
      child: InkWell(
        onTap: url == null ? null : () => launchUrl(url),
        borderRadius: BorderRadius.circular(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border(
              left: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 3,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.webPageSiteName ?? 'Link preview',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (attachment.webPageTitle case final title?) ...[
                  const SizedBox(height: 3),
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                ],
                if (attachment.webPageDescription case final description?) ...[
                  const SizedBox(height: 3),
                  Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (imagePath case final path?) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(path),
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  attachment.webPageUrl!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContact(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = attachment.contactName ?? label;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            child: const Icon(Icons.person_outline),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleSmall),
                if (attachment.contactPhoneNumber case final phone?
                    when phone.isNotEmpty)
                  Text(phone, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoice(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final amount = attachment.invoiceTotalAmount;
    final price = amount == null || attachment.invoiceCurrency == null
        ? null
        : '${amount / 100} ${attachment.invoiceCurrency}';
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.receipt_long_outlined, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      attachment.invoiceTitle ?? 'Invoice',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              if (attachment.invoiceDescription case final description?
                  when description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(description),
              ],
              if (price != null) ...[
                const SizedBox(height: 8),
                Text(
                  price,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
              if (onPayInvoice != null) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: onPayInvoice,
                  icon: const Icon(Icons.payment_outlined),
                  label: const Text('Pay'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaidMedia(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, color: colors.primary),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Paid media · ${attachment.paidMediaCount} item(s)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocation(BuildContext context) {
    final latitude = attachment.latitude;
    final longitude = attachment.longitude;
    final coordinates = latitude == null || longitude == null
        ? null
        : '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
    final expiresIn = attachment.isLiveLocation
        ? attachment.locationExpiresIn
        : null;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
      child: InkWell(
        onTap: onOpenLocation,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 34,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      attachment.isLiveLocation
                          ? 'Live location'
                          : attachment.locationTitle ?? label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (coordinates != null)
                      Text(
                        coordinates,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (expiresIn case final seconds? when seconds > 0)
                      Text(
                        'Active for ${seconds}s',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (attachment.locationAddress case final address?
                        when address.isNotEmpty)
                      Text(
                        address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (onOpenLocation != null)
                      Text(
                        'Open in maps',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoto(BuildContext context) {
    final dimensions = _mediaDimensions;
    final path = attachment.localPath;
    if (path == null) {
      final thumbnailPath = attachment.thumbnailLocalPath;
      if (thumbnailPath != null) {
        return _buildUndownloadedMediaPreview(
          context,
          thumbnailPath: thumbnailPath,
          width: dimensions.width,
          height: dimensions.height,
        );
      }
      return _mediaPlaceholder(
        context,
        icon: Icons.photo_outlined,
        actionLabel: isDownloading
            ? '${appLocalizationsOf(context).downloadingMedia}'
                  '${attachment.downloadProgressPercent == null ? '' : ' · ${attachment.downloadProgressPercent}%'}'
            : appLocalizationsOf(context).downloadMedia,
        onPressed: isDownloading ? onCancelDownload : onDownload,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: GestureDetector(
        onTap: onOpen,
        child: Image.file(
          File(path),
          width: dimensions.width,
          height: dimensions.height,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => _mediaPlaceholder(
            context,
            icon: Icons.broken_image_outlined,
            actionLabel: label,
          ),
        ),
      ),
    );
  }

  Widget _buildVideo(BuildContext context) {
    final dimensions = _mediaDimensions;
    final path = attachment.localPath;
    final duration = attachment.durationSeconds;
    if (path != null &&
        (Platform.isWindows ||
            Platform.isAndroid ||
            Platform.isIOS ||
            Platform.isMacOS)) {
      return InlineVideoPlayer(path: path, autoplay: autoplayVideo);
    }
    final thumbnailPath = attachment.thumbnailLocalPath;
    if (path == null && thumbnailPath != null) {
      return _buildUndownloadedMediaPreview(
        context,
        thumbnailPath: thumbnailPath,
        width: dimensions.width,
        height: dimensions.height,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Material(
        color: Colors.black,
        child: InkWell(
          onTap: path != null ? onOpen : (isDownloading ? null : onDownload),
          child: SizedBox(
            width: dimensions.width,
            height: dimensions.height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (attachment.thumbnailLocalPath case final thumbnailPath?)
                  Positioned.fill(
                    child: Image.file(
                      File(thumbnailPath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.expand(),
                    ),
                  ),
                Icon(
                  path == null && attachment.thumbnailLocalPath == null
                      ? Icons.movie_outlined
                      : Icons.play_circle_fill,
                  size: 58,
                  color: Colors.white.withValues(alpha: 0.94),
                ),
                if (duration != null)
                  Positioned(
                    left: 10,
                    top: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          _formatDuration(duration),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                if (path == null || isDownloading)
                  Positioned(
                    bottom: 8,
                    left: 12,
                    right: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isDownloading)
                          LinearProgressIndicator(
                            value: attachment.downloadProgressPercent == null
                                ? null
                                : attachment.downloadProgressPercent! / 100,
                            color: Colors.white,
                            backgroundColor: Colors.white24,
                          ),
                        Text(
                          isDownloading
                              ? '${appLocalizationsOf(context).downloadingMedia}'
                                    '${attachment.downloadProgressPercent == null ? '' : ' · ${attachment.downloadProgressPercent}%'}'
                              : appLocalizationsOf(context).downloadMedia,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        if (isDownloading && onCancelDownload != null)
                          TextButton(
                            onPressed: onCancelDownload,
                            child: Text(appLocalizationsOf(context).cancel),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUndownloadedMediaPreview(
    BuildContext context, {
    required String thumbnailPath,
    required double width,
    required double height,
  }) {
    final downloadAction = isDownloading ? onCancelDownload : onDownload;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Image.file(
                File(thumbnailPath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Colors.black26),
              ),
            ),
            ColoredBox(color: Colors.black.withValues(alpha: .08)),
            Center(
              child: Material(
                color: Colors.black.withValues(alpha: .68),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: downloadAction,
                  child: const SizedBox.square(
                    dimension: 54,
                    child: Icon(
                      Icons.download_rounded,
                      size: 31,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            if (isDownloading)
              Positioned(
                left: 12,
                right: 12,
                bottom: 8,
                child: LinearProgressIndicator(
                  value: attachment.downloadProgressPercent == null
                      ? null
                      : attachment.downloadProgressPercent! / 100,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mediaPlaceholder(
    BuildContext context, {
    required IconData icon,
    required String actionLabel,
    VoidCallback? onPressed,
  }) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 300,
        height: 170,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 44),
            const SizedBox(height: 8),
            Text(actionLabel),
          ],
        ),
      ),
    ),
  );

  static String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return '$minutes:${remainder.toString().padLeft(2, '0')}';
  }

  static IconData _mediaIcon(TelegramMediaKind kind) => switch (kind) {
    TelegramMediaKind.photo => Icons.photo_outlined,
    TelegramMediaKind.video => Icons.play_circle_outline,
    TelegramMediaKind.document => Icons.insert_drive_file_outlined,
    TelegramMediaKind.audio => Icons.music_note_outlined,
    TelegramMediaKind.voiceNote => Icons.mic_none,
    TelegramMediaKind.animation => Icons.gif_box_outlined,
    TelegramMediaKind.sticker => Icons.sticky_note_2_outlined,
    TelegramMediaKind.contact => Icons.contact_page_outlined,
    TelegramMediaKind.location => Icons.location_on_outlined,
  };

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

final class _VoiceNoteWaveformPainter extends CustomPainter {
  const _VoiceNoteWaveformPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const samples = [
      4.0,
      8.0,
      13.0,
      7.0,
      16.0,
      10.0,
      5.0,
      14.0,
      18.0,
      9.0,
      6.0,
      12.0,
      16.0,
      8.0,
      5.0,
      11.0,
      15.0,
      7.0,
      4.0,
      10.0,
      17.0,
      12.0,
      6.0,
      14.0,
      9.0,
      5.0,
      13.0,
      16.0,
      8.0,
      4.0,
    ];
    final step = size.width / samples.length;
    final center = size.height / 2;
    for (var index = 0; index < samples.length; index++) {
      final height = samples[index].clamp(3, size.height);
      final x = (index + .5) * step;
      canvas.drawLine(
        Offset(x, center - height / 2),
        Offset(x, center + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceNoteWaveformPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _EmptyChatGreetingCard extends StatelessWidget {
  const _EmptyChatGreetingCard({
    required this.description,
    required this.sticker,
    required this.onTap,
  });

  final String description;
  final TelegramSticker? sticker;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Material(
        color: colors.primary.withValues(alpha: .76),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Semantics(
            button: onTap != null,
            label: onTap == null ? null : 'Send greeting sticker',
            child: SizedBox(
              width: 216,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: _GreetingStickerVisual(sticker: sticker),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GreetingStickerVisual extends StatefulWidget {
  const _GreetingStickerVisual({required this.sticker});

  final TelegramSticker? sticker;

  @override
  State<_GreetingStickerVisual> createState() => _GreetingStickerVisualState();
}

class _GreetingStickerVisualState extends State<_GreetingStickerVisual> {
  VideoPlayerController? _video;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  @override
  void didUpdateWidget(covariant _GreetingStickerVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sticker?.localPath != widget.sticker?.localPath ||
        oldWidget.sticker?.isVideo != widget.sticker?.isVideo) {
      _disposeVideo();
      _initializeVideo();
    }
  }

  Future<void> _initializeVideo() async {
    final sticker = widget.sticker;
    final path = sticker?.localPath;
    if (sticker?.isVideo != true || path == null || path.isEmpty) return;
    final controller = VideoPlayerController.file(File(path));
    _video = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (mounted && identical(_video, controller)) setState(() {});
    } on Object {
      if (identical(_video, controller)) {
        await controller.dispose();
        _video = null;
        if (mounted) setState(() {});
      }
    }
  }

  void _disposeVideo() {
    final video = _video;
    _video = null;
    if (video != null) unawaited(video.dispose());
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sticker = widget.sticker;
    final path = sticker?.localPath;
    if (path == null || path.isEmpty) {
      return _fallbackSticker(sticker);
    }
    if (sticker?.isVideo == true) {
      final video = _video;
      return video?.value.isInitialized == true
          ? FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: video!.value.size.width,
                height: video.value.size.height,
                child: VideoPlayer(video),
              ),
            )
          : _fallbackSticker(sticker);
    }
    if (sticker?.isAnimated == true) {
      return Lottie.file(
        File(path),
        decoder: LottieComposition.decodeGZip,
        fit: BoxFit.contain,
        repeat: true,
        errorBuilder: (_, _, _) => _fallbackSticker(sticker),
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => _fallbackSticker(sticker),
    );
  }

  Widget _fallbackSticker(TelegramSticker? sticker) => Center(
    child: Text(
      sticker?.emoji.isNotEmpty == true ? sticker!.emoji : '👋',
      style: const TextStyle(fontSize: 76),
    ),
  );
}

class _SendRestrictedBar extends StatelessWidget {
  const _SendRestrictedBar();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Icon(Icons.lock_outline, size: 19),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  appLocalizationsOf(context).sendMessagesDisabledByAdmins,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SendCapabilityLoadingBar extends StatelessWidget {
  const _SendCapabilityLoadingBar();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SizedBox(
      height: 48,
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.canSend,
    required this.canSendMedia,
    required this.canSendVoiceTranslation,
    required this.canSendVoiceNote,
    required this.isVoiceTranslationRecording,
    required this.onSendText,
    required this.onScheduleText,
    required this.onSendWhenOnlineText,
    required this.onSendSilentlyText,
    required this.onDraftChanged,
    required this.onTranslateDraft,
    required this.onStartVoiceTranslation,
    required this.onFinishVoiceTranslation,
    required this.onCancelVoiceTranslation,
    required this.onSendVoiceNote,
    required this.onSendMedia,
    required this.onCaptureMedia,
    required this.onSendContact,
    required this.onSendLocation,
    required this.onCreatePoll,
    required this.onOpenStickerPicker,
    required this.onTranslateAndSend,
    required this.sendTranslationsDirectly,
  });

  final TextEditingController controller;
  final bool canSend;
  final bool canSendMedia;
  final bool canSendVoiceTranslation;
  final bool canSendVoiceNote;
  final bool isVoiceTranslationRecording;
  final ValueChanged<String>? onSendText;
  final ValueChanged<DateTime>? onScheduleText;
  final ValueChanged<String>? onSendWhenOnlineText;
  final ValueChanged<String>? onSendSilentlyText;
  final ValueChanged<String>? onDraftChanged;
  final ValueChanged<String>? onTranslateDraft;
  final VoidCallback? onStartVoiceTranslation;
  final VoidCallback? onFinishVoiceTranslation;
  final VoidCallback? onCancelVoiceTranslation;
  final VoidCallback? onSendVoiceNote;
  final VoidCallback? onSendMedia;
  final VoidCallback? onCaptureMedia;
  final VoidCallback? onSendContact;
  final VoidCallback? onSendLocation;
  final VoidCallback? onCreatePoll;
  final VoidCallback? onOpenStickerPicker;
  final Future<void> Function(String)? onTranslateAndSend;
  final bool sendTranslationsDirectly;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final tokens = TelegramChatVisualTokens.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: Material(
          color: tokens.composerBackground,
          elevation: tokens.isDark ? 2 : 1,
          shadowColor: Colors.black26,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: tokens.composerBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                return Row(
                  children: [
                    Builder(
                      builder: (buttonContext) => IconButton(
                        onPressed: canSendMedia || canSend
                            ? () => _showAttachmentMenu(buttonContext)
                            : null,
                        tooltip: l10n.attachMedia,
                        icon: const Icon(Icons.attach_file),
                      ),
                    ),
                    Expanded(
                      child: Shortcuts(
                        shortcuts: const <ShortcutActivator, Intent>{
                          SingleActivator(LogicalKeyboardKey.enter):
                              _SubmitDraftIntent(),
                        },
                        child: Actions(
                          actions: <Type, Action<Intent>>{
                            _SubmitDraftIntent:
                                CallbackAction<_SubmitDraftIntent>(
                                  onInvoke: (_) {
                                    _submitConfigured();
                                    return null;
                                  },
                                ),
                          },
                          child: TextField(
                            controller: controller,
                            enabled: canSend,
                            minLines: 1,
                            maxLines: 5,
                            textInputAction: TextInputAction.send,
                            onChanged: onDraftChanged,
                            onSubmitted: (_) => _submitConfigured(),
                            decoration: InputDecoration(
                              hintText: l10n.sendMessage,
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (hasText)
                      IconButton(
                        onPressed:
                            canSend &&
                                (sendTranslationsDirectly
                                    ? onTranslateAndSend != null
                                    : onTranslateDraft != null)
                            ? () => _submitConfigured(translate: true)
                            : null,
                        tooltip: l10n.translateMessage,
                        icon: const Icon(Icons.translate),
                      ),
                    if (onOpenStickerPicker != null)
                      IconButton(
                        onPressed: onOpenStickerPicker,
                        tooltip: 'Stickers and custom emoji',
                        icon: const Icon(Icons.sticky_note_2_outlined),
                      ),
                    Builder(
                      builder: (buttonContext) => Tooltip(
                        message: hasText
                            ? l10n.sendMessage
                            : canSendVoiceTranslation
                            ? '${l10n.mediaVoiceMessage} · ${l10n.voiceTranslation}'
                            : l10n.mediaVoiceMessage,
                        child: GestureDetector(
                          onLongPress:
                              hasText &&
                                  (onScheduleText != null ||
                                      onSendWhenOnlineText != null ||
                                      onSendSilentlyText != null)
                              ? () => _showSendOptions(buttonContext)
                              : null,
                          onLongPressStart: !hasText && canSendVoiceTranslation
                              ? (_) => onStartVoiceTranslation?.call()
                              : null,
                          onLongPressEnd: !hasText && canSendVoiceTranslation
                              ? (_) => onFinishVoiceTranslation?.call()
                              : null,
                          onLongPressCancel: canSendVoiceTranslation
                              ? onCancelVoiceTranslation
                              : null,
                          child: IconButton.filled(
                            onPressed: hasText
                                ? canSend &&
                                          (sendTranslationsDirectly
                                              ? onTranslateAndSend != null
                                              : onSendText != null)
                                      ? _submitConfigured
                                      : null
                                : canSendVoiceNote
                                ? onSendVoiceNote
                                : null,
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 160),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                    scale: animation,
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    ),
                                  ),
                              child: Icon(
                                hasText ? Icons.send : Icons.mic_none,
                                key: ValueKey<bool>(hasText),
                                color: isVoiceTranslationRecording
                                    ? Theme.of(context).colorScheme.error
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAttachmentMenu(BuildContext anchorContext) async {
    // Telegram keeps this menu anchored to the composer on every form factor.
    // A bottom sheet makes the action list feel disconnected from the paperclip
    // and does not match the compact mobile layout.
    final action = await _showDesktopAttachmentMenu(anchorContext);
    switch (action) {
      case _AttachmentAction.media:
      case _AttachmentAction.file:
      case _AttachmentAction.music:
      case _AttachmentAction.article:
        onSendMedia?.call();
      case _AttachmentAction.contact:
        onSendContact?.call();
      case _AttachmentAction.location:
        onSendLocation?.call();
      case _AttachmentAction.poll:
        onCreatePoll?.call();
      case _AttachmentAction.checklist:
      case _AttachmentAction.wallet:
      case null:
        return;
    }
  }

  Future<_AttachmentAction?> _showDesktopAttachmentMenu(
    BuildContext anchorContext,
  ) {
    final button = anchorContext.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(anchorContext).overlay!.context.findRenderObject()!
            as RenderBox;
    final topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight = button.localToGlobal(
      button.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    final items = _desktopAttachmentItems(anchorContext);
    // The desktop Telegram/Unigram footer uses compact 32 px rows. Give
    // showMenu an explicit top and bottom for the popup: its bottom edge is
    // the top edge of the composer, so it grows upward without a gap.
    final menuHeight = items.length * 32.0 + 8.0;
    final position = RelativeRect.fromLTRB(
      topLeft.dx,
      topLeft.dy - menuHeight,
      overlay.size.width - bottomRight.dx,
      overlay.size.height - topLeft.dy,
    );
    return showMenu<_AttachmentAction>(
      context: anchorContext,
      position: position,
      color: Theme.of(anchorContext).colorScheme.surface,
      elevation: 8,
      menuPadding: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0x22000000)),
      ),
      constraints: const BoxConstraints.tightFor(width: 160),
      items: items,
    );
  }

  List<PopupMenuEntry<_AttachmentAction>> _desktopAttachmentItems(
    BuildContext context,
  ) => [
    if (canSendMedia && onSendMedia != null)
      const PopupMenuItem(
        value: _AttachmentAction.media,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.image_outlined,
          label: 'Photo or Video',
        ),
      ),
    if (canSendMedia && onSendMedia != null)
      const PopupMenuItem(
        value: _AttachmentAction.file,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.insert_drive_file_outlined,
          label: 'File',
        ),
      ),
    if (canSendMedia && onSendMedia != null)
      const PopupMenuItem(
        value: _AttachmentAction.music,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.music_note_outlined,
          label: 'Music',
        ),
      ),
    if (canSendMedia && onSendMedia != null)
      const PopupMenuItem(
        value: _AttachmentAction.article,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.article_outlined,
          label: 'Article',
        ),
      ),
    if (canSend && onSendLocation != null)
      const PopupMenuItem(
        value: _AttachmentAction.location,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.location_on_outlined,
          label: 'Location',
        ),
      ),
    if (canSend && onCreatePoll != null)
      const PopupMenuItem(
        value: _AttachmentAction.poll,
        height: 32,
        child: _AttachmentMenuLabel(icon: Icons.poll_outlined, label: 'Poll'),
      ),
    if (canSend)
      const PopupMenuItem(
        value: _AttachmentAction.checklist,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.check_box_outlined,
          label: 'Checklist',
        ),
      ),
    if (canSend && onSendContact != null)
      const PopupMenuItem(
        value: _AttachmentAction.contact,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.person_outline,
          label: 'Contact',
        ),
      ),
    if (canSend)
      const PopupMenuItem(
        value: _AttachmentAction.wallet,
        height: 32,
        child: _AttachmentMenuLabel(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Wallet',
        ),
      ),
  ];

  void _submit(ValueChanged<String> callback, {required bool clear}) {
    final text = controller.text;
    if (text.trim().isEmpty) return;
    callback(text);
    if (clear) controller.clear();
  }

  void _submitConfigured({bool translate = false}) {
    final text = controller.text;
    if (text.trim().isEmpty) return;
    if (sendTranslationsDirectly && onTranslateAndSend != null) {
      unawaited(onTranslateAndSend!(text));
    } else if (translate) {
      if (onTranslateDraft != null) _submit(onTranslateDraft!, clear: false);
    } else if (onSendText != null) {
      _submit(onSendText!, clear: true);
    }
  }

  Future<void> _showSendOptions(BuildContext buttonContext) async {
    final button = buttonContext.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(buttonContext).overlay!.context.findRenderObject()!
            as RenderBox;
    final topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight = button.localToGlobal(
      button.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    final l10n = appLocalizationsOf(buttonContext);
    final action = await showMenu<_SendAction>(
      context: buttonContext,
      position: RelativeRect.fromRect(
        Rect.fromPoints(topLeft, bottomRight),
        Offset.zero & overlay.size,
      ),
      color: Theme.of(buttonContext).colorScheme.surface,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        if (onSendSilentlyText != null)
          PopupMenuItem<_SendAction>(
            value: _SendAction.silent,
            height: 40,
            child: _AttachmentMenuLabel(
              icon: Icons.notifications_off_outlined,
              label: l10n.sendWithoutSound,
            ),
          ),
        if (onSendWhenOnlineText != null)
          PopupMenuItem<_SendAction>(
            value: _SendAction.whenOnline,
            height: 40,
            child: _AttachmentMenuLabel(
              icon: Icons.mark_email_unread_outlined,
              label: l10n.sendWhenOnline,
            ),
          ),
        if (onScheduleText != null)
          PopupMenuItem<_SendAction>(
            value: _SendAction.schedule,
            height: 40,
            child: _AttachmentMenuLabel(
              icon: Icons.schedule_outlined,
              label: l10n.scheduleMessage,
            ),
          ),
      ],
    );
    if (action == _SendAction.silent) {
      final text = controller.text;
      if (text.trim().isNotEmpty) {
        onSendSilentlyText?.call(text);
        controller.clear();
      }
    } else if (action == _SendAction.whenOnline) {
      final text = controller.text;
      if (text.trim().isNotEmpty) {
        onSendWhenOnlineText?.call(text);
        controller.clear();
      }
    } else if (action == _SendAction.schedule && buttonContext.mounted) {
      await _pickScheduleTime(buttonContext);
    }
  }

  Future<void> _pickScheduleTime(BuildContext context) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 367)),
      initialDate: now,
    );
    if (date == null || !context.mounted) return;
    final suggested = now.add(const Duration(minutes: 5));
    if (!context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(suggested),
    );
    if (time == null || !context.mounted) return;
    final scheduleAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduleAt.isAfter(DateTime.now())) return;
    onScheduleText!(scheduleAt);
    controller.clear();
  }
}

enum _AttachmentAction {
  media,
  file,
  music,
  article,
  contact,
  location,
  poll,
  checklist,
  wallet,
}

enum _SendAction { silent, whenOnline, schedule }

enum _ChatHeaderMenuAction { settings, forumTopics, scheduledMessages }

final class _AttachmentMenuLabel extends StatelessWidget {
  const _AttachmentMenuLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18),
      const SizedBox(width: 12),
      Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
    ],
  );
}

final class _SubmitDraftIntent extends Intent {
  const _SubmitDraftIntent();
}

/// Light chat surface matched to the supplied Unigram reference: a green/yellow
/// wash with a dense, low-contrast doodle field. Dark mode keeps the app theme.
