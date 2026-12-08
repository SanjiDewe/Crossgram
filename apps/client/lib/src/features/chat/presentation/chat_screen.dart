import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../../../../src/telegram/application/telegram_message_capabilities_port.dart';
import '../application/chat_history_state.dart';
import '../application/chat_message_reducer.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';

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

  @override
  void dispose() {
    _draftController.dispose();
    _messagesController
      ..removeListener(_checkOlderHistory)
      ..dispose();
    super.dispose();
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
    return Scaffold(
      appBar: AppBar(
        title: Row(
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
                  Text(
                    _connectionLabel(widget.connectionState, l10n),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (widget.onOpenSettings != null)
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
          ),
        ],
      ),
    );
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
    TelegramConnectionState.ready => l10n.telegramConnected,
    TelegramConnectionState.connecting => l10n.telegramConnecting,
    TelegramConnectionState.offline => l10n.telegramOffline,
    TelegramConnectionState.closed => l10n.telegramDisconnected,
  };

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
        return;
      }
      if (!mounted) return;
    }
    final l10n = appLocalizationsOf(context);
    final actions = <({IconData icon, String label, _MessageAction action})>[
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

enum _MessageAction { reply, translate, copy, edit, forward, delete }

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    this.showSender = false,
    required this.onOpenActions,
    this.onTranslate,
    this.onDownloadMedia,
    this.onOpenMedia,
  });

  final LocalMessageState message;
  final bool showSender;
  final VoidCallback? onTranslate;
  final ValueChanged<Offset?> onOpenActions;
  final ValueChanged<TelegramMediaAttachment>? onDownloadMedia;
  final ValueChanged<String>? onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final translated = message.translatedText;
    final sender = message.sender;
    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => onOpenActions(null),
        onSecondaryTapDown: (details) => onOpenActions(details.globalPosition),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
          decoration: BoxDecoration(
            color: message.isOutgoing
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showSender && sender != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    sender.displayName ?? '#${sender.id}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (message.media case final media?)
                _MediaMessageCard(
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.originalText.isNotEmpty)
                    Expanded(child: SelectableText(message.originalText)),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onOpenActions(null),
                    tooltip: l10n.messageActions,
                    icon: const Icon(Icons.more_vert, size: 18),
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
                    semanticLabel: _statusLabel(message.status),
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

  static String _statusLabel(TelegramMessageStatus status) => switch (status) {
    TelegramMessageStatus.sending => 'Mengirim',
    TelegramMessageStatus.sent => 'Terkirim menurut Telegram',
    TelegramMessageStatus.failed => 'Gagal menurut Telegram',
    TelegramMessageStatus.read => 'Dibaca menurut Telegram',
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

class _MediaMessageCard extends StatelessWidget {
  const _MediaMessageCard({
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
    final details = <String>[
      ?attachment.fileName,
      if (attachment.fileSize case final size?) _formatBytes(size),
      if (attachment.durationSeconds case final seconds?) '${seconds}s',
    ];
    return Container(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 340),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (attachment.kind == TelegramMediaKind.photo &&
              attachment.localPath != null)
            GestureDetector(
              onTap: onOpen,
              child: Image.file(
                File(attachment.localPath!),
                width: 260,
                height: 220,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    Icon(_mediaIcon(attachment.kind), size: 56),
              ),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_mediaIcon(attachment.kind), size: 28),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (isDownloading)
                        Text(appLocalizationsOf(context).downloadingMedia),
                      if (details.isNotEmpty)
                        Text(
                          details.join(' • '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          if (isDownloading)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(appLocalizationsOf(context).downloadingMedia),
            )
          else if (onDownload != null || onOpen != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onOpen ?? onDownload,
                icon: Icon(onOpen != null ? Icons.open_in_new : Icons.download),
                label: Text(
                  onOpen != null
                      ? appLocalizationsOf(context).openMedia
                      : appLocalizationsOf(context).downloadMedia,
                ),
              ),
            ),
        ],
      ),
    );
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
                child: TextField(
                  controller: controller,
                  enabled: canSend,
                  minLines: 1,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: l10n.sendMessage,
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                onPressed: canSend && onTranslateDraft != null
                    ? () => _submit(onTranslateDraft!, clear: false)
                    : null,
                tooltip: l10n.translateMessage,
                icon: const Icon(Icons.translate),
              ),
              IconButton.filled(
                onPressed: canSend && onSendText != null
                    ? () => _submit(onSendText!, clear: true)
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
}
