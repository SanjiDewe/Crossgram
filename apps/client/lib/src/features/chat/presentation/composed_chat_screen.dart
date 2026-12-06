import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations_context.dart';
import '../../../app/sanovabase_composition_root.dart';
import '../../../telegram/application/telegram_message_actions_port.dart';
import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/application/telegram_send_reconciliation.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../../translation/application/outgoing_translation_controller.dart';
import '../../translation/presentation/preferences_screen.dart';
import '../../payment/presentation/payment_purchase_screen.dart';
import '../../voice_translation/application/voice_translation_controller.dart';
import '../application/chat_message_reducer.dart';
import '../application/telegram_runtime_controller.dart';
import '../domain/chat_id.dart';
import 'chat_list_screen.dart';
import 'chat_screen.dart';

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

final class _ComposedChatScreenState extends State<ComposedChatScreen> {
  late final ChatId _chatId = widget.initialThread.summary.chatId;
  late final OutgoingTranslationController _outgoing = widget.composition
      .outgoingFor(_chatId);
  late final VoiceTranslationController _voice = widget.composition.voiceFor(
    _chatId,
  );
  bool _operationInProgress = false;
  Future<void> Function()? _cancelOperation;

  @override
  void initState() {
    super.initState();
    unawaited(widget.runtime.loadChatHistory(_chatId));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.runtime,
    builder: (context, _) {
      final state = widget.runtime.presentationState;
      final thread = _findThread(state) ?? widget.initialThread;
      return ChatScreen(
        title: thread.summary.title,
        avatarLocalPath: thread.summary.avatarLocalPath,
        connectionState: state.connectionState,
        messages: thread.messages,
        historyState: widget.runtime.historyStateFor(_chatId),
        onRetryHistory: () =>
            unawaited(widget.runtime.loadChatHistory(_chatId)),
        onLoadOlderHistory: () =>
            unawaited(widget.runtime.loadOlderChatHistory(_chatId)),
        onSendText: _operationInProgress
            ? null
            : (text) => unawaited(_sendPlainText(text)),
        onSendMedia: _operationInProgress
            ? null
            : () => unawaited(_pickAndSendMedia()),
        onDownloadMedia: _operationInProgress
            ? null
            : (media) {
                final fileId = media.fileId;
                if (fileId != null) {
                  unawaited(
                    _runOperation(() => widget.runtime.downloadMedia(fileId)),
                  );
                }
              },
        onOpenMedia: (path) => unawaited(launchUrl(Uri.file(path))),
        onTranslateDraft: _operationInProgress
            ? null
            : (text) => unawaited(_translateDraft(text)),
        onTranslateMessage: _operationInProgress
            ? null
            : (message) => unawaited(_translateMessage(message)),
        onReplyText: _messageActions == null || _operationInProgress
            ? null
            : (text, message) => unawaited(_replyText(text, message)),
        onEditMessage: _messageActions == null || _operationInProgress
            ? null
            : (message) => unawaited(_editMessage(message)),
        onDeleteMessage: _messageActions == null || _operationInProgress
            ? null
            : (message) => unawaited(_deleteMessage(message)),
        onForwardMessage: _messageActions == null || _operationInProgress
            ? null
            : (message) => unawaited(_forwardMessage(message)),
        onStartVoiceTranslation: _operationInProgress
            ? null
            : () => unawaited(_startVoiceTranslation()),
        onOpenSettings: () => Navigator.of(context).push(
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
        ),
        operationInProgress: _operationInProgress,
        onCancelOperation: _cancelOperation == null
            ? null
            : () => unawaited(_cancelActiveOperation()),
      );
    },
  );

  ChatThreadPresentation? _findThread(ChatListPresentationState state) {
    for (final thread in state.threads) {
      if (thread.summary.chatId == _chatId) {
        return thread;
      }
    }
    return null;
  }

  TelegramMessageActionsPort? get _messageActions =>
      widget.composition.messageActions;

  Future<void> _pickAndSendMedia() async {
    final file = await openFile();
    if (file == null || !mounted) return;
    final extension = file.name.split('.').last.toLowerCase();
    final mimeType = file.mimeType ?? '';
    final kind = switch (mimeType.split('/').first) {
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
    await _runOperation(() async {
      final result = await widget.composition.sendMedia(
        chatId: _chatId,
        media: TelegramOutgoingMedia(
          path: file.path,
          fileName: file.name,
          mimeType: mimeType,
          kind: kind,
        ),
      );
      _showSendResult(result.status);
    });
  }

  Future<void> _sendPlainText(String text) async {
    await _runOperation(() async {
      final result = await widget.composition.sendPlainText(
        chatId: _chatId,
        text: text,
      );
      _showSendResult(result.status);
    }, cancel: _outgoing.cancel);
  }

  Future<void> _translateDraft(String text) async {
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

  Future<void> _translateMessage(LocalMessageState message) async {
    await _runOperation(
      () => widget.runtime.translateMessage(
        chatId: message.identity.chatId,
        messageId: message.identity.messageId,
      ),
      cancel: () => widget.runtime.cancelMessageTranslation(
        chatId: message.identity.chatId,
        messageId: message.identity.messageId,
      ),
    );
  }

  Future<void> _replyText(String text, LocalMessageState message) async {
    await _runOperation(() async {
      final result = await widget.composition.replyText(
        chatId: _chatId,
        replyToMessageId: message.identity.messageId,
        text: text,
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
      () => actions.editText(
        chatId: _chatId,
        messageId: message.identity.messageId,
        text: edited,
      ),
    );
  }

  Future<void> _deleteMessage(LocalMessageState message) async {
    final actions = _messageActions;
    if (actions == null) return;
    final revoke = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appLocalizationsOf(context).deleteMessagePrompt),
        content: Text(appLocalizationsOf(context).deleteMessageExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(appLocalizationsOf(context).cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(appLocalizationsOf(context).deleteForMe),
          ),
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
    await _runOperation(
      () => actions.forwardMessage(
        fromChatId: _chatId,
        messageId: message.identity.messageId,
        toChatId: target,
      ),
    );
  }

  Future<void> _startVoiceTranslation() async {
    await _runOperation(() async {
      await _voice.pressMic();
      if (!mounted) return;
      if (_voice.state.phase != VoiceTranslationPhase.recording) {
        _showSafeMessage(appLocalizationsOf(context).microphoneStartFailed);
        return;
      }
      final shouldProcess = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(appLocalizationsOf(context).voiceTranslation),
          content: Text(appLocalizationsOf(context).recordingActiveNotice),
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
      if (shouldProcess != true) {
        await _voice.cancel();
        return;
      }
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
