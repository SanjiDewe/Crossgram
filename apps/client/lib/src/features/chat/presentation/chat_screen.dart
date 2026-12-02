import 'package:material_ui/material_ui.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../application/chat_message_reducer.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.title,
    required this.connectionState,
    required this.messages,
    this.onSendText,
    this.onTranslateDraft,
    this.onTranslateMessage,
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
  final VoidCallback? onStartVoiceTranslation;
  final VoidCallback? onOpenSettings;
  final bool operationInProgress;
  final VoidCallback? onCancelOperation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draftController = TextEditingController();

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
          _Composer(
            controller: _draftController,
            canSend: canSend,
            onSendText: widget.onSendText,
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
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({super.key, required this.message, this.onTranslate});

  final LocalMessageState message;
  final VoidCallback? onTranslate;

  @override
  Widget build(BuildContext context) {
    final translated = message.translatedText;
    return Align(
      alignment: message.isOutgoing
          ? Alignment.centerRight
          : Alignment.centerLeft,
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
            Text(message.originalText),
            if (translated != null) ...[
              const Divider(height: 16),
              Text(
                translated,
                key: ValueKey('${message.identity.hashCode}-translation'),
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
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
                message.translationPhase != LocalTranslationPhase.translating &&
                onTranslate != null)
              TextButton(
                onPressed: onTranslate,
                child: const Text('Terjemahkan'),
              ),
          ],
        ),
      ),
    );
  }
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
                    ? () => _submit(onTranslateDraft!)
                    : null,
                tooltip: 'Terjemahkan sebelum kirim',
                icon: const Icon(Icons.translate),
              ),
              IconButton.filled(
                onPressed: canSend && onSendText != null
                    ? () => _submit(onSendText!)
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

  void _submit(ValueChanged<String> callback) {
    final text = controller.text;
    if (text.trim().isEmpty) return;
    callback(text);
  }
}
