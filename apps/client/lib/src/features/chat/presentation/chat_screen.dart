import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../application/chat_message_reducer.dart';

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
    this.onSendText,
    this.onTranslateDraft,
    this.onTranslateMessage,
    this.onReplyText,
    this.onEditMessage,
    this.onDeleteMessage,
    this.onForwardMessage,
    this.onStartVoiceTranslation,
    this.onOpenSettings,
    this.operationInProgress = false,
    this.onCancelOperation,
  });

  final String title;
  final TelegramConnectionState connectionState;
  final List<LocalMessageState> messages;
  final ValueChanged<String>? onSendText;
  final ValueChanged<String>? onTranslateDraft;
  final ValueChanged<LocalMessageState>? onTranslateMessage;
  final ReplyTextCallback? onReplyText;
  final ValueChanged<LocalMessageState>? onEditMessage;
  final ValueChanged<LocalMessageState>? onDeleteMessage;
  final ValueChanged<LocalMessageState>? onForwardMessage;
  final VoidCallback? onStartVoiceTranslation;
  final VoidCallback? onOpenSettings;
  final bool operationInProgress;
  final VoidCallback? onCancelOperation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draftController = TextEditingController();
  LocalMessageState? _replyingTo;

  @override
  void dispose() {
    _draftController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = widget.connectionState == TelegramConnectionState.ready;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title),
            Text(
              _connectionLabel(widget.connectionState),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          if (widget.onOpenSettings != null)
            IconButton(
              onPressed: widget.onOpenSettings,
              tooltip: 'Pengaturan chat',
              icon: const Icon(Icons.settings_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: widget.messages.isEmpty
                ? const Center(
                    child: Text('Belum ada pesan di chat lokal ini.'),
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: widget.messages.length,
                    itemBuilder: (context, reverseIndex) {
                      final index = widget.messages.length - reverseIndex - 1;
                      final message = widget.messages[index];
                      return _MessageBubble(
                        key: ValueKey(message.identity),
                        message: message,
                        onTranslate: widget.onTranslateMessage == null
                            ? null
                            : () => widget.onTranslateMessage!(message),
                        onOpenActions: () => _openMessageActions(message),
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
                  label: const Text('Batalkan operasi'),
                ),
              ),
          ],
          if (_replyingTo case final message?)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.reply),
                title: const Text('Membalas pesan'),
                subtitle: Text(
                  message.originalText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  onPressed: () => setState(() => _replyingTo = null),
                  tooltip: 'Batalkan balasan',
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          _Composer(
            controller: _draftController,
            canSend: canSend,
            onSendText: _submitText,
            onTranslateDraft: widget.onTranslateDraft,
            onStartVoiceTranslation: widget.onStartVoiceTranslation,
          ),
        ],
      ),
    );
  }

  static String _connectionLabel(TelegramConnectionState state) =>
      switch (state) {
        TelegramConnectionState.ready => 'online',
        TelegramConnectionState.connecting => 'menghubungkan…',
        TelegramConnectionState.offline => 'offline',
        TelegramConnectionState.closed => 'terputus',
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

  Future<void> _openMessageActions(LocalMessageState message) async {
    final action = await showModalBottomSheet<_MessageAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children:
              [
                    if (widget.onReplyText != null)
                      const ListTile(
                        leading: Icon(Icons.reply),
                        title: Text('Balas'),
                        onTap: null,
                      ),
                    if (!message.isOutgoing &&
                        widget.onTranslateMessage != null)
                      const ListTile(
                        leading: Icon(Icons.translate),
                        title: Text('Terjemahkan'),
                        onTap: null,
                      ),
                    const ListTile(
                      leading: Icon(Icons.copy_outlined),
                      title: Text('Salin'),
                      onTap: null,
                    ),
                    if (message.isOutgoing && widget.onEditMessage != null)
                      const ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit'),
                        onTap: null,
                      ),
                    if (widget.onForwardMessage != null)
                      const ListTile(
                        leading: Icon(Icons.forward),
                        title: Text('Teruskan'),
                        onTap: null,
                      ),
                    if (widget.onDeleteMessage != null)
                      const ListTile(
                        leading: Icon(Icons.delete_outline),
                        title: Text('Hapus'),
                        onTap: null,
                      ),
                  ]
                  .map((tile) {
                    final label = (tile.title! as Text).data!;
                    final value = _MessageAction.values.firstWhere(
                      (item) => item.label == label,
                    );
                    return ListTile(
                      leading: tile.leading,
                      title: tile.title,
                      onTap: () => Navigator.of(context).pop(value),
                    );
                  })
                  .toList(growable: false),
        ),
      ),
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
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Pesan disalin.')));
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

enum _MessageAction {
  reply('Balas'),
  translate('Terjemahkan'),
  copy('Salin'),
  edit('Edit'),
  forward('Teruskan'),
  delete('Hapus');

  const _MessageAction(this.label);
  final String label;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.onOpenActions,
    this.onTranslate,
  });

  final LocalMessageState message;
  final VoidCallback? onTranslate;
  final VoidCallback onOpenActions;

  @override
  Widget build(BuildContext context) {
    final translated = message.translatedText;
    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onOpenActions,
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: SelectableText(message.originalText)),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onOpenActions,
                    tooltip: 'Aksi pesan',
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
                  child: const Text('Terjemahkan'),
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
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.canSend,
    required this.onSendText,
    required this.onTranslateDraft,
    required this.onStartVoiceTranslation,
  });

  final TextEditingController controller;
  final bool canSend;
  final ValueChanged<String>? onSendText;
  final ValueChanged<String>? onTranslateDraft;
  final VoidCallback? onStartVoiceTranslation;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Material(
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            children: [
              IconButton(
                onPressed: canSend ? onStartVoiceTranslation : null,
                tooltip: 'Voice Translation',
                icon: const Icon(Icons.mic_none),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: canSend,
                  minLines: 1,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    hintText: 'Pesan',
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                onPressed: canSend && onTranslateDraft != null
                    ? () => _submit(onTranslateDraft!, clear: false)
                    : null,
                tooltip: 'Terjemahkan sebelum kirim',
                icon: const Icon(Icons.translate),
              ),
              IconButton.filled(
                onPressed: canSend && onSendText != null
                    ? () => _submit(onSendText!, clear: true)
                    : null,
                tooltip: 'Kirim teks',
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
