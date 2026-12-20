import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_payment_port.dart';
import '../../../telegram/application/telegram_secret_chat_port.dart';
import '../../../telegram/application/telegram_story_port.dart';
import '../../../telegram/domain/telegram_payment_models.dart';
import '../../../telegram/domain/telegram_secret_chat_models.dart';
import '../../../telegram/domain/telegram_story_models.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../domain/chat_id.dart';
import 'camera_media_capture_dialog.dart';
import 'telegram_web_app_screen.dart';

final class TelegramNativeFeaturesScreen extends StatefulWidget {
  const TelegramNativeFeaturesScreen({
    super.key,
    required this.client,
    required this.chatId,
    this.peerUserId,
  });

  final TelegramClientPort client;
  final ChatId chatId;
  final int? peerUserId;

  @override
  State<TelegramNativeFeaturesScreen> createState() =>
      _TelegramNativeFeaturesScreenState();
}

final class _TelegramNativeFeaturesScreenState
    extends State<TelegramNativeFeaturesScreen> {
  late final TelegramStoryPort? _stories = widget.client is TelegramStoryPort
      ? widget.client as TelegramStoryPort
      : null;
  late final TelegramPaymentPort? _payments =
      widget.client is TelegramPaymentPort
      ? widget.client as TelegramPaymentPort
      : null;
  late final TelegramSecretChatPort? _secretChats =
      widget.client is TelegramSecretChatPort
      ? widget.client as TelegramSecretChatPort
      : null;
  final _messageIdController = TextEditingController();
  final _invoiceTitleController = TextEditingController(text: 'Telegram item');
  final _invoiceDescriptionController = TextEditingController();
  final _invoiceAmountController = TextEditingController(text: '100');
  final _storyVideoDurationController = TextEditingController(text: '10');
  final _paymentCredentialKindController = TextEditingController(text: 'new');
  final _paymentCredentialController = TextEditingController();
  final _ttlController = TextEditingController(text: '60');
  Future<List<TelegramStory>>? _storiesFuture;
  Future<List<TelegramStarPaymentOption>>? _starOptionsFuture;
  TelegramSecretChat? _secretChat;
  TelegramPaymentForm? _paymentForm;
  bool _fingerprintConfirmed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refreshStories();
    _starOptionsFuture = _payments?.getStarPaymentOptions();
  }

  @override
  void dispose() {
    _messageIdController.dispose();
    _invoiceTitleController.dispose();
    _invoiceDescriptionController.dispose();
    _invoiceAmountController.dispose();
    _storyVideoDurationController.dispose();
    _paymentCredentialKindController.dispose();
    _paymentCredentialController.dispose();
    _ttlController.dispose();
    super.dispose();
  }

  void _refreshStories() {
    final port = _stories;
    if (port != null) {
      setState(() {
        _storiesFuture = port.loadChatActiveStories(chatId: widget.chatId);
      });
    }
  }

  Future<void> _postStory() async {
    final port = _stories;
    if (port == null) return;
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Images', extensions: ['jpg', 'jpeg', 'png']),
      ],
    );
    if (file == null || !mounted) return;
    await _run('Posting story', () async {
      await port.postPhotoStory(
        chatId: widget.chatId,
        filePath: file.path,
        privacy: TelegramStoryPrivacy.everyone,
        activePeriod: 86400,
        protectContent: false,
      );
      _refreshStories();
    });
  }

  Future<void> _captureStory() async {
    final port = _stories;
    if (port == null || !mounted) return;
    final capture = await showCameraMediaCaptureDialog(context);
    if (capture == null || capture.isVideoNote || !mounted) return;
    await _run('Posting captured story', () async {
      await port.postPhotoStory(
        chatId: widget.chatId,
        filePath: capture.file.path,
        privacy: TelegramStoryPrivacy.everyone,
        activePeriod: 86400,
        protectContent: false,
      );
      _refreshStories();
    });
  }

  Future<void> _postVideoStory() async {
    final port = _stories;
    final duration = double.tryParse(_storyVideoDurationController.text.trim());
    if (port == null || duration == null || duration <= 0) return;
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Videos', extensions: ['mp4', 'mov', 'm4v']),
      ],
    );
    if (file == null || !mounted) return;
    await _run('Posting video story', () async {
      await port.postVideoStory(
        chatId: widget.chatId,
        filePath: file.path,
        durationSeconds: duration,
        privacy: TelegramStoryPrivacy.everyone,
        activePeriod: 86400,
        protectContent: false,
      );
      _refreshStories();
    });
  }

  Future<void> _createSecretChat() async {
    final port = _secretChats;
    final userId = widget.peerUserId;
    if (port == null || userId == null) return;
    await _run('Creating secret chat', () async {
      final secret = await port.createNewSecretChat(userId: userId);
      if (mounted) setState(() => _secretChat = secret);
    });
  }

  Future<void> _setSecretTtl() async {
    final port = _secretChats;
    final seconds = int.tryParse(_ttlController.text.trim());
    if (port == null ||
        seconds == null ||
        seconds < 0 ||
        !_fingerprintConfirmed) {
      return;
    }
    await _run('Updating secret-chat timer', () async {
      await port.setMessageTtl(chatId: widget.chatId.value, seconds: seconds);
    });
  }

  Future<void> _sendInvoice() async {
    final port = _payments;
    final amount = int.tryParse(_invoiceAmountController.text.trim());
    if (port == null || amount == null || amount <= 0) return;
    await _run('Sending Telegram invoice', () async {
      await port.sendInvoice(
        chatId: widget.chatId,
        invoice: TelegramInvoiceDraft(
          currency: 'USD',
          priceParts: [TelegramPricePart(label: 'Item', amount: amount)],
          title: _invoiceTitleController.text.trim(),
          description: _invoiceDescriptionController.text.trim(),
          payload: utf8.encode(
            'invoice-${DateTime.now().microsecondsSinceEpoch}',
          ),
        ),
      );
    });
  }

  Future<void> _loadPaymentForm() async {
    final port = _payments;
    final messageId = int.tryParse(_messageIdController.text.trim());
    if (port == null || messageId == null) return;
    await _run('Loading payment form', () async {
      final form = await port.getPaymentForm(
        chatId: widget.chatId,
        messageId: messageId,
      );
      if (!mounted) return;
      setState(() => _paymentForm = form);
      final providerUrl = form.providerUrl;
      if (providerUrl != null) {
        final uri = Uri.tryParse(providerUrl);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          throw const FormatException('Payment provider URL is not HTTPS');
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TelegramWebAppScreen(uri: uri),
          ),
        );
      } else {
        _showMessage('Payment form: ${form.kind}, Stars: ${form.starCount}');
      }
    });
  }

  Future<void> _submitPaymentForm() async {
    final port = _payments;
    final form = _paymentForm;
    final messageId = int.tryParse(_messageIdController.text.trim());
    if (port == null || form == null || messageId == null) return;
    final kind = _paymentCredentialKindController.text.trim();
    final data = _paymentCredentialController.text.trim();
    if (kind.isEmpty || data.isEmpty) return;
    await _run('Submitting payment form', () async {
      final result = await port.submitPaymentForm(
        chatId: widget.chatId,
        messageId: messageId,
        paymentFormId: form.id,
        credentials: TelegramPaymentCredentials(kind: kind, data: data),
      );
      if (!mounted) return;
      _paymentCredentialController.clear();
      if (result.verificationUrl.isNotEmpty) {
        final uri = Uri.tryParse(result.verificationUrl);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          throw const FormatException('Payment verification URL is not HTTPS');
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TelegramWebAppScreen(uri: uri),
          ),
        );
      }
    });
  }

  Future<void> _run(String label, Future<void> Function() operation) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation();
      if (mounted) _showMessage('$label completed');
    } on Object catch (error) {
      if (mounted) _showMessage('$label failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Telegram features')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _storiesSection(),
        const SizedBox(height: 16),
        _paymentsSection(),
        const SizedBox(height: 16),
        _secretChatSection(),
      ],
    ),
  );

  Widget _storiesSection() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Stories', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          if (_stories == null)
            const Text('Stories are unavailable in this TDLib client.')
          else ...[
            Row(
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _refreshStories,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _busy ? null : _postStory,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Post photo'),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _storyVideoDurationController,
                    decoration: const InputDecoration(labelText: 'Video sec'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _busy ? null : _postVideoStory,
                  icon: const Icon(Icons.video_library_outlined),
                  label: const Text('Post video'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _busy ? null : _captureStory,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Camera'),
                ),
              ],
            ),
            FutureBuilder<List<TelegramStory>>(
              future: _storiesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                final stories = snapshot.data ?? const <TelegramStory>[];
                if (stories.isEmpty) return const Text('No active stories.');
                return Column(
                  children: [
                    for (final story in stories)
                      ListTile(
                        title: Text('Story #${story.storyId}'),
                        subtitle: Text(
                          story.caption.isEmpty ? 'No caption' : story.caption,
                        ),
                        trailing: IconButton(
                          tooltip: 'Mark read',
                          onPressed: () => _run(
                            'Opening story',
                            () => _stories.openStory(
                              posterChatId: story.posterChatId,
                              storyId: story.storyId,
                            ),
                          ),
                          icon: const Icon(Icons.visibility_outlined),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    ),
  );

  Widget _paymentsSection() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Telegram payments and Stars',
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 8),
          if (_payments == null)
            const Text('Payments are unavailable in this TDLib client.')
          else ...[
            TextField(
              controller: _invoiceTitleController,
              decoration: const InputDecoration(labelText: 'Invoice title'),
            ),
            TextField(
              controller: _invoiceDescriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            TextField(
              controller: _invoiceAmountController,
              decoration: const InputDecoration(
                labelText: 'Amount (smallest USD unit)',
              ),
              keyboardType: TextInputType.number,
            ),
            FilledButton.icon(
              onPressed: _busy ? null : _sendInvoice,
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Send invoice'),
            ),
            TextField(
              controller: _messageIdController,
              decoration: const InputDecoration(
                labelText: 'Invoice message ID',
              ),
              keyboardType: TextInputType.number,
            ),
            OutlinedButton(
              onPressed: _busy ? null : _loadPaymentForm,
              child: const Text('Load payment form'),
            ),
            if (_paymentForm != null) ...[
              Text('Payment form #${_paymentForm!.id}: ${_paymentForm!.kind}'),
              TextField(
                controller: _paymentCredentialKindController,
                decoration: const InputDecoration(
                  labelText: 'Credential kind (new/saved/applePay/googlePay)',
                ),
              ),
              TextField(
                controller: _paymentCredentialController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Provider credential JSON (not stored)',
                ),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _submitPaymentForm,
                child: const Text('Submit payment securely'),
              ),
            ],
            FutureBuilder<List<TelegramStarPaymentOption>>(
              future: _starOptionsFuture,
              builder: (context, snapshot) => Text(
                snapshot.hasError
                    ? 'Stars unavailable: ${snapshot.error}'
                    : 'Stars options: ${snapshot.data?.length ?? 0}',
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _secretChatSection() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Secret chat', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          const Text(
            'Plaintext is excluded from translation and backend processing.',
          ),
          if (_secretChats == null || widget.peerUserId == null)
            const Text('Secret chats are unavailable for this conversation.')
          else ...[
            FilledButton.icon(
              onPressed: _busy ? null : _createSecretChat,
              icon: const Icon(Icons.lock_outline),
              label: const Text('Create secret chat'),
            ),
            if (_secretChat case final secret?) ...[
              Text(
                'Key fingerprint: ${secret.keyHash.map((value) => value.toRadixString(16).padLeft(2, '0')).join()}',
                style: const TextStyle(fontFamily: 'monospace'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'I confirmed this fingerprint with the other device',
                ),
                value: _fingerprintConfirmed,
                onChanged: (value) =>
                    setState(() => _fingerprintConfirmed = value ?? false),
              ),
            ],
            TextField(
              controller: _ttlController,
              decoration: const InputDecoration(
                labelText: 'TTL seconds (0 disables)',
              ),
              keyboardType: TextInputType.number,
            ),
            OutlinedButton(
              onPressed: _busy ? null : _setSecretTtl,
              child: const Text('Set self-destruct timer'),
            ),
            if (_secretChat case final secret?)
              Text('Secret chat #${secret.id}: ${secret.state.name}'),
          ],
        ],
      ),
    ),
  );
}
