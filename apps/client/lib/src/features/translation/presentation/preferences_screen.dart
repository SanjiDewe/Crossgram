import 'package:material_ui/material_ui.dart';

import '../../chat/domain/chat_id.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../application/translation_preferences.dart';

final class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({
    super.key,
    required this.preferences,
    this.chatId,
    this.subscription,
    this.onRefreshSubscription,
    this.onSave,
  });

  final TranslationPreferences preferences;
  final ChatId? chatId;
  final SubscriptionOverview? subscription;
  final Future<void> Function()? onRefreshSubscription;
  final Future<void> Function()? onSave;

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  late final TextEditingController _languageController;
  late bool _sendDirectly;
  late bool _autoTranslateIncoming;
  bool _refreshing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final chatId = widget.chatId;
    _languageController = TextEditingController(
      text: chatId == null
          ? widget.preferences.defaultTargetLanguage
          : widget.preferences.settingsFor(chatId).targetLanguage,
    );
    _sendDirectly = widget.preferences.sendDirectly;
    _autoTranslateIncoming = chatId == null
        ? false
        : widget.preferences.settingsFor(chatId).autoTranslateIncoming;
  }

  @override
  void dispose() {
    _languageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatId = widget.chatId;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Terjemahan', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _languageController,
            decoration: const InputDecoration(
              labelText: 'Bahasa target default',
              helperText: 'Dapat diganti untuk chat tertentu.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kirim terjemahan langsung'),
            subtitle: const Text(
              'Jika nonaktif, hasil terjemahan selalu ditampilkan sebagai preview.',
            ),
            value: _sendDirectly,
            onChanged: (value) => setState(() => _sendDirectly = value),
          ),
          if (chatId != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Terjemahkan pesan masuk otomatis'),
              subtitle: const Text(
                'Hanya berlaku untuk pesan baru di chat ini.',
              ),
              value: _autoTranslateIncoming,
              onChanged: (value) =>
                  setState(() => _autoTranslateIncoming = value),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Menyimpan…' : 'Simpan pengaturan'),
          ),
          const SizedBox(height: 28),
          Text('Subscription', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          SubscriptionOverviewCard(
            overview: widget.subscription,
            refreshing: _refreshing,
            onRefresh: widget.onRefreshSubscription == null
                ? null
                : _refreshSubscription,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final language = _languageController.text.trim();
    if (language.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bahasa target tidak boleh kosong.')),
      );
      return;
    }
    final chatId = widget.chatId;
    if (chatId == null) {
      widget.preferences.setDefaultTargetLanguage(language);
    } else {
      widget.preferences.setChatTargetLanguage(chatId, language);
    }
    widget.preferences.setSendDirectly(_sendDirectly);
    if (chatId != null) {
      widget.preferences.setAutoTranslateIncoming(
        chatId,
        _autoTranslateIncoming,
      );
    }
    setState(() => _saving = true);
    try {
      await widget.onSave?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengaturan tersimpan secara lokal.')),
        );
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengaturan belum dapat disimpan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refreshSubscription() async {
    setState(() => _refreshing = true);
    try {
      await widget.onRefreshSubscription!();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }
}

final class SubscriptionOverviewCard extends StatelessWidget {
  const SubscriptionOverviewCard({
    super.key,
    required this.overview,
    this.refreshing = false,
    this.onRefresh,
  });

  final SubscriptionOverview? overview;
  final bool refreshing;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final value = overview;
    if (value == null) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Subscription belum dimuat'),
          subtitle: Text('Status akan tampil setelah sesi backend aktif.'),
        ),
      );
    }
    final active = value.active;
    final waiting = value.paidWaitingCapacity;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            ListTile(
              leading: Icon(
                active == null
                    ? Icons.hourglass_top_outlined
                    : Icons.verified_outlined,
              ),
              title: Text(
                active == null
                    ? waiting.isEmpty
                          ? 'AI tidak aktif'
                          : 'Pembayaran selesai • menunggu kapasitas'
                    : 'Paket aktif: ${active.planCode}',
              ),
              subtitle: Text(
                active == null
                    ? waiting.isEmpty
                          ? 'Belum ada entitlement aktif.'
                          : 'Posisi antrean pembayaran: ${waiting.first.waitingPosition}'
                    : '${active.quotas.length} jenis kuota tersedia',
              ),
            ),
            if (value.queued.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Paket queued: ${value.queued.length}'),
                ),
              ),
            if (onRefresh != null)
              TextButton.icon(
                onPressed: refreshing ? null : () => onRefresh!(),
                icon: refreshing
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: const Text('Muat ulang status'),
              ),
          ],
        ),
      ),
    );
  }
}
