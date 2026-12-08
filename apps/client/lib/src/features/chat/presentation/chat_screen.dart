import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../../../../src/telegram/application/telegram_message_capabilities_port.dart';
import '../application/chat_history_state.dart';
import '../application/chat_message_reducer.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'telegram_formatted_text.dart';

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
    this.chatKind = TelegramChatKind.privateChat,
    this.historyState = const ChatHistoryState(phase: ChatHistoryPhase.loaded),
    this.avatarLocalPath,
    this.presence,
    this.memberCount,
    this.onTranslateAndSend,
    this.sendTranslationsDirectly = false,
    this.onSendText,
    this.onTranslateDraft,
    this.onTranslateMessage,
    this.onReplyText,
    this.onEditMessage,
    this.onDeleteMessage,
    this.onForwardMessage,
    this.onStartVoiceTranslation,
    this.onFinishVoiceTranslation,
    this.onCancelVoiceTranslation,
    this.onSendVoiceNote,
    this.voiceTranslationRecording = false,
    this.onOpenSettings,
    this.operationInProgress = false,
    this.onCancelOperation,
    this.onDownloadMedia,
    this.onOpenMedia,
    this.onOpenTelegramProfile,
    this.onSendMedia,
    this.onRetryHistory,
    this.onLoadOlderHistory,
    this.loadMessageCapabilities,
    this.canSendText = true,
    this.canSendMedia = true,
    this.canSendVoiceNote = true,
  });

  final String title;
  final String? avatarLocalPath;
  final TelegramUserPresence? presence;
  final int? memberCount;
  final Future<bool> Function(String)? onTranslateAndSend;
  final bool sendTranslationsDirectly;
  final TelegramConnectionState connectionState;
  final List<LocalMessageState> messages;
  final TelegramChatKind chatKind;
  final ChatHistoryState historyState;
  final ValueChanged<String>? onSendText;
  final ValueChanged<String>? onTranslateDraft;
  final ValueChanged<LocalMessageState>? onTranslateMessage;
  final ReplyTextCallback? onReplyText;
  final ValueChanged<LocalMessageState>? onEditMessage;
  final ValueChanged<LocalMessageState>? onDeleteMessage;
  final ValueChanged<LocalMessageState>? onForwardMessage;
  final VoidCallback? onStartVoiceTranslation;
  final VoidCallback? onFinishVoiceTranslation;
  final VoidCallback? onCancelVoiceTranslation;
  final VoidCallback? onSendVoiceNote;
  final bool voiceTranslationRecording;
  final VoidCallback? onOpenSettings;
  final bool operationInProgress;
  final VoidCallback? onCancelOperation;
  final ValueChanged<TelegramMediaAttachment>? onDownloadMedia;
  final ValueChanged<String>? onOpenMedia;
  final Future<void> Function({int? userId, String? username})?
  onOpenTelegramProfile;
  final VoidCallback? onSendMedia;
  final VoidCallback? onRetryHistory;
  final VoidCallback? onLoadOlderHistory;
  final Future<TelegramMessageCapabilities> Function(LocalMessageState)?
  loadMessageCapabilities;
  final bool canSendText;
  final bool canSendMedia;
  final bool canSendVoiceNote;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draftController = TextEditingController();
  late final ScrollController _messagesController = ScrollController()
    ..addListener(_checkOlderHistory);
  LocalMessageState? _replyingTo;
  final Set<MessageIdentity> _selectedMessages = {};
  final Set<MessageIdentity> _nonCopyableSelectedMessages = {};

  @override
  void dispose() {
    _draftController.dispose();
    _messagesController
      ..removeListener(_checkOlderHistory)
      ..dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final available = widget.messages
        .map((message) => message.identity)
        .toSet();
    _selectedMessages.retainAll(available);
    _nonCopyableSelectedMessages.retainAll(_selectedMessages);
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
    final selectedMessages = widget.messages
        .where((message) => _selectedMessages.contains(message.identity))
        .toList(growable: false);
    final selectionMode = selectedMessages.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: selectionMode
            ? Text(l10n.selectedMessagesCount(selectedMessages.length))
            : Row(
                children: [
                  if (widget.avatarLocalPath case final path?) ...[
                    CircleAvatar(
                      radius: 18,
                      backgroundImage: FileImage(File(path)),
                      onBackgroundImageError: (_, _) {},
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_headerStatus(context, l10n) case final status?)
                          Text(
                            status,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          if (selectionMode) ...[
            if (selectedMessages.every(
              (message) =>
                  !_nonCopyableSelectedMessages.contains(message.identity),
            ))
              IconButton(
                onPressed: () => _copySelectedMessages(selectedMessages, l10n),
                tooltip: l10n.copySelectedMessages,
                icon: const Icon(Icons.copy_outlined),
              ),
            IconButton(
              onPressed: () => setState(() {
                _selectedMessages.clear();
                _nonCopyableSelectedMessages.clear();
              }),
              tooltip: l10n.cancelSelection,
              icon: const Icon(Icons.close),
            ),
          ] else if (widget.onOpenSettings != null)
            IconButton(
              onPressed: widget.onOpenSettings,
              tooltip: l10n.settings,
              icon: const Icon(Icons.settings_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          if (widget.historyState.phase == ChatHistoryPhase.failed &&
              widget.messages.isNotEmpty)
            ListTile(
              dense: true,
              leading: const Icon(Icons.error_outline),
              title: Text(l10n.chatHistoryLoadFailed),
              trailing: TextButton(
                onPressed: widget.onRetryHistory,
                child: Text(l10n.retry),
              ),
            ),
          if (widget.historyState.phase == ChatHistoryPhase.loading &&
              widget.messages.isNotEmpty)
            const LinearProgressIndicator(),
          Expanded(
            child: widget.messages.isEmpty
                ? _emptyHistoryState(l10n)
                : ListView.builder(
                    controller: _messagesController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount:
                        widget.messages.length +
                        (widget.historyState.hasOlderMessages ? 1 : 0),
                    itemBuilder: (context, reverseIndex) {
                      if (reverseIndex >= widget.messages.length) {
                        return _olderHistoryControl(l10n);
                      }
                      final index = widget.messages.length - reverseIndex - 1;
                      final message = widget.messages[index];
                      return _MessageBubble(
                        key: ValueKey(message.identity),
                        message: message,
                        isSelected: _selectedMessages.contains(
                          message.identity,
                        ),
                        selectionMode: selectionMode,
                        onSelect: () =>
                            unawaited(_selectMessageFromTap(message)),
                        showSender:
                            !message.isOutgoing &&
                            (widget.chatKind == TelegramChatKind.basicGroup ||
                                widget.chatKind == TelegramChatKind.supergroup),
                        onTranslate:
                            widget.onTranslateMessage == null ||
                                message.originalText.trim().isEmpty
                            ? null
                            : () => widget.onTranslateMessage!(message),
                        onDownloadMedia: widget.onDownloadMedia,
                        onOpenMedia: widget.onOpenMedia,
                        onOpenTelegramProfile: widget.onOpenTelegramProfile,
                        onOpenActions: (position) =>
                            _openMessageActions(message, position: position),
                      );
                    },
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
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                  onPressed: () => setState(() => _replyingTo = null),
                  tooltip: l10n.cancel,
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          if (!selectionMode)
            _Composer(
              controller: _draftController,
              canSend: canSend,
              canSendMedia: canSendMedia,
              canSendVoiceTranslation: canSend,
              canSendVoiceNote:
                  widget.connectionState == TelegramConnectionState.ready &&
                  widget.canSendVoiceNote,
              isVoiceTranslationRecording: widget.voiceTranslationRecording,
              onSendText: _submitText,
              onTranslateDraft: widget.onTranslateDraft,
              onStartVoiceTranslation: widget.onStartVoiceTranslation,
              onFinishVoiceTranslation: widget.onFinishVoiceTranslation,
              onCancelVoiceTranslation: widget.onCancelVoiceTranslation,
              onSendVoiceNote: widget.onSendVoiceNote,
              onSendMedia: widget.onSendMedia,
              onTranslateAndSend:
                  widget.onTranslateAndSend == null || _replyingTo != null
                  ? null
                  : _translateAndSend,
              sendTranslationsDirectly:
                  widget.sendTranslationsDirectly && _replyingTo == null,
            ),
        ],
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
              const SizedBox(height: 8),
              TextButton(
                onPressed: widget.onRetryHistory,
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
        ChatHistoryPhase.loaded => Center(child: Text(l10n.noMessagesHint)),
      };

  Widget _olderHistoryControl(AppLocalizations l10n) {
    if (widget.historyState.isLoadingOlder) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 8),
              Text(l10n.loadingOlderMessages),
            ],
          ),
        ),
      );
    }
    if (widget.historyState.olderLoadFailed) {
      return Center(
        child: TextButton(
          onPressed: widget.onLoadOlderHistory,
          child: Text(l10n.chatHistoryLoadFailedRetry),
        ),
      );
    }
    return Center(
      child: TextButton(
        onPressed: widget.onLoadOlderHistory,
        child: Text(l10n.loadOlderMessages),
      ),
    );
  }

  void _checkOlderHistory() {
    if (!_messagesController.hasClients ||
        !widget.historyState.hasOlderMessages ||
        widget.historyState.isLoadingOlder ||
        widget.historyState.olderLoadFailed) {
      return;
    }
    final position = _messagesController.position;
    if (position.maxScrollExtent > 0 &&
        position.maxScrollExtent - position.pixels < 160) {
      widget.onLoadOlderHistory?.call();
    }
  }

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
      if (message.isOutgoing &&
          message.media == null &&
          message.originalText.isNotEmpty &&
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
      case _MessageAction.edit:
        widget.onEditMessage?.call(message);
      case _MessageAction.forward:
        widget.onForwardMessage?.call(message);
      case _MessageAction.delete:
        widget.onDeleteMessage?.call(message);
    }
  }
}

enum _MessageAction { select, reply, translate, copy, edit, forward, delete }

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.isSelected,
    required this.selectionMode,
    required this.onSelect,
    this.showSender = false,
    required this.onOpenActions,
    this.onTranslate,
    this.onDownloadMedia,
    this.onOpenMedia,
    this.onOpenTelegramProfile,
  });

  final LocalMessageState message;
  final bool isSelected;
  final bool selectionMode;
  final VoidCallback onSelect;
  final bool showSender;
  final VoidCallback? onTranslate;
  final ValueChanged<Offset?> onOpenActions;
  final ValueChanged<TelegramMediaAttachment>? onDownloadMedia;
  final ValueChanged<String>? onOpenMedia;
  final Future<void> Function({int? userId, String? username})?
  onOpenTelegramProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final translated = message.translatedText;
    final sender = message.sender;
    final media = message.media;
    final isBareMedia =
        media != null &&
        message.originalText.isEmpty &&
        translated == null &&
        !isSelected;
    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: GestureDetector(
        onTap: selectionMode ? onSelect : null,
        onLongPress: selectionMode ? null : () => onOpenActions(null),
        onSecondaryTapDown: (details) => onOpenActions(details.globalPosition),
        child: Container(
          constraints: BoxConstraints(maxWidth: media == null ? 520 : 380),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: isBareMedia
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(12, 9, 12, 7),
          decoration: BoxDecoration(
            color: isBareMedia
                ? Colors.transparent
                : isSelected
                ? Theme.of(context).colorScheme.secondaryContainer
                : message.isOutgoing
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            border: isSelected
                ? Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 2,
                  )
                : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showSender && sender != null)
                InkWell(
                  onTap:
                      sender.kind == TelegramSenderKind.user &&
                          onOpenTelegramProfile != null
                      ? () =>
                            unawaited(onOpenTelegramProfile!(userId: sender.id))
                      : null,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 10,
                          backgroundImage: sender.avatarLocalPath == null
                              ? null
                              : FileImage(File(sender.avatarLocalPath!)),
                          onBackgroundImageError: sender.avatarLocalPath == null
                              ? null
                              : (_, _) {},
                          child: sender.avatarLocalPath == null
                              ? const Icon(Icons.person, size: 13)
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
                  onOpen: media.localPath == null
                      ? null
                      : () => onOpenMedia?.call(media.localPath!),
                  isDownloading: media.isDownloading,
                ),
              if (message.unsupportedContentType != null)
                Text(l10n.unsupportedTelegramContent),
              if (message.originalText.isNotEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TelegramFormattedText(
                        text: message.originalText,
                        entities: message.entities,
                        selectable: !selectionMode,
                        onOpenTelegramProfile: onOpenTelegramProfile,
                      ),
                    ),
                  ],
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
              if (message.translationPhase == LocalTranslationPhase.translating)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              if (!message.isOutgoing &&
                  translated == null &&
                  message.translationPhase !=
                      LocalTranslationPhase.translating &&
                  onTranslate != null)
                TextButton(
                  onPressed: onTranslate,
                  child: Text(l10n.translateMessage),
                ),
              if (message.isOutgoing)
                Align(
                  alignment: Alignment.centerRight,
                  child: Icon(
                    _statusIcon(message.status),
                    size: 16,
                    semanticLabel: _statusLabel(message.status, l10n),
                  ),
                ),
            ],
          ),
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
      };
}

class _MediaMessageContent extends StatelessWidget {
  const _MediaMessageContent({
    required this.attachment,
    required this.label,
    this.onDownload,
    this.onOpen,
    this.isDownloading = false,
  });

  final TelegramMediaAttachment attachment;
  final String label;
  final VoidCallback? onDownload;
  final VoidCallback? onOpen;
  final bool isDownloading;

  @override
  Widget build(BuildContext context) {
    if (attachment.kind == TelegramMediaKind.photo) {
      return _buildPhoto(context);
    }
    if (attachment.kind == TelegramMediaKind.video) {
      return _buildVideo(context);
    }

    final details = <String>[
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
                if (isDownloading)
                  Text(appLocalizationsOf(context).downloadingMedia)
                else if (onDownload != null || onOpen != null)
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

  Widget _buildPhoto(BuildContext context) {
    final path = attachment.localPath;
    if (path == null) {
      return _mediaPlaceholder(
        context,
        icon: Icons.photo_outlined,
        actionLabel: isDownloading
            ? appLocalizationsOf(context).downloadingMedia
            : appLocalizationsOf(context).downloadMedia,
        onPressed: isDownloading ? null : onDownload,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: GestureDetector(
        onTap: onOpen,
        child: Image.file(
          File(path),
          width: 360,
          height: 360,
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
    final path = attachment.localPath;
    final duration = attachment.durationSeconds;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Material(
        color: Colors.black,
        child: InkWell(
          onTap: path != null ? onOpen : (isDownloading ? null : onDownload),
          child: SizedBox(
            width: 360,
            height: 220,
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
                    child: Text(
                      isDownloading
                          ? appLocalizationsOf(context).downloadingMedia
                          : appLocalizationsOf(context).downloadMedia,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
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
  };

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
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
    required this.onTranslateDraft,
    required this.onStartVoiceTranslation,
    required this.onFinishVoiceTranslation,
    required this.onCancelVoiceTranslation,
    required this.onSendVoiceNote,
    required this.onSendMedia,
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
  final ValueChanged<String>? onTranslateDraft;
  final VoidCallback? onStartVoiceTranslation;
  final VoidCallback? onFinishVoiceTranslation;
  final VoidCallback? onCancelVoiceTranslation;
  final VoidCallback? onSendVoiceNote;
  final VoidCallback? onSendMedia;
  final Future<void> Function(String)? onTranslateAndSend;
  final bool sendTranslationsDirectly;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    return SafeArea(
      top: false,
      child: Material(
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            children: [
              Tooltip(
                message: '${l10n.mediaVoiceMessage} · ${l10n.voiceTranslation}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: canSendVoiceNote ? onSendVoiceNote : null,
                  onLongPressStart: canSendVoiceTranslation
                      ? (_) => onStartVoiceTranslation?.call()
                      : null,
                  onLongPressEnd: canSendVoiceTranslation
                      ? (_) => onFinishVoiceTranslation?.call()
                      : null,
                  onLongPressCancel: onCancelVoiceTranslation,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Semantics(
                      button: true,
                      label: l10n.mediaVoiceMessage,
                      hint: l10n.voiceTranslation,
                      child: Icon(
                        isVoiceTranslationRecording
                            ? Icons.mic
                            : Icons.mic_none,
                        color: isVoiceTranslationRecording
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: canSendMedia ? onSendMedia : null,
                tooltip: l10n.attachMedia,
                icon: const Icon(Icons.attach_file),
              ),
              Expanded(
                child: Shortcuts(
                  shortcuts: const <ShortcutActivator, Intent>{
                    SingleActivator(LogicalKeyboardKey.enter):
                        _SubmitDraftIntent(),
                  },
                  child: Actions(
                    actions: <Type, Action<Intent>>{
                      _SubmitDraftIntent: CallbackAction<_SubmitDraftIntent>(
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
                      onSubmitted: (_) => _submitConfigured(),
                      decoration: InputDecoration(
                        hintText: l10n.sendMessage,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),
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
              IconButton.filled(
                onPressed:
                    canSend &&
                        (sendTranslationsDirectly
                            ? onTranslateAndSend != null
                            : onSendText != null)
                    ? _submitConfigured
                    : null,
                tooltip: l10n.sendMessage,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
}

final class _SubmitDraftIntent extends Intent {
  const _SubmitDraftIntent();
}
