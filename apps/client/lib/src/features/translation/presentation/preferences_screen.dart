import 'package:material_ui/material_ui.dart';

import '../../chat/domain/chat_id.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../application/translation_preferences.dart';
import '../../../app/application_language_controller.dart';
import '../../../l10n/app_localizations_context.dart';

final class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({
    super.key,
    required this.preferences,
    this.applicationLanguage,
    this.chatId,
    this.subscription,
    this.onRefreshSubscription,
    this.onSave,
    this.onOpenSupportTelegram,
    this.onOpenSupportEmail,
    this.onOpenPaymentPurchase,
  });

  final TranslationPreferences preferences;
  final ApplicationLanguageController? applicationLanguage;
  final ChatId? chatId;
  final SubscriptionOverview? subscription;
  final Future<void> Function()? onRefreshSubscription;
  final Future<void> Function()? onSave;
  final Future<bool> Function()? onOpenSupportTelegram;
  final Future<bool> Function()? onOpenSupportEmail;
  final VoidCallback? onOpenPaymentPurchase;

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  static const _translationLanguages = <({String value, String name})>[
    (value: 'Arabic', name: 'العربية'),
    (value: 'German', name: 'Deutsch'),
    (value: 'English', name: 'English'),
    (value: 'Spanish', name: 'Español'),
    (value: 'French', name: 'Français'),
    (value: 'Indonesian', name: 'Bahasa Indonesia'),
    (value: 'Japanese', name: '日本語'),
    (value: 'Korean', name: '한국어'),
    (value: 'Portuguese', name: 'Português'),
    (value: 'Russian', name: 'Русский'),
    (value: 'Ukrainian', name: 'Українська'),
    (value: 'Simplified Chinese', name: '简体中文'),
    (value: 'Traditional Chinese (Hong Kong)', name: '繁體中文（香港）'),
    (value: 'Traditional Chinese (Taiwan)', name: '繁體中文（台灣）'),
    (value: 'Turkish', name: 'Türkçe'),
  ];

  late String _targetLanguage;
  late bool _sendDirectly;
  late bool _autoTranslateIncoming;
  bool _refreshing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final chatId = widget.chatId;
    final storedLanguage = chatId == null
        ? widget.preferences.defaultTargetLanguage
        : widget.preferences.settingsFor(chatId).targetLanguage;
    _targetLanguage = storedLanguage == 'Indonesia'
        ? 'Indonesian'
        : storedLanguage;
    _sendDirectly = widget.preferences.sendDirectly;
    _autoTranslateIncoming = chatId == null
        ? false
        : widget.preferences.settingsFor(chatId).autoTranslateIncoming;
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatId = widget.chatId;
    final l10n = appLocalizationsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.languageSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (widget.applicationLanguage case final applicationLanguage?)
            DropdownButtonFormField<String>(
              initialValue: applicationLanguage.language.tag,
              decoration: InputDecoration(labelText: l10n.appLanguage),
              items: [
                for (final language in ApplicationLanguageController.languages)
                  DropdownMenuItem<String>(
                    value: language.tag,
                    child: Text(language.nativeName),
                  ),
              ],
              onChanged: (tag) {
                if (tag != null) {
                  applicationLanguage.setLanguage(tag);
                }
              },
            ),
          const SizedBox(height: 24),
          Text(
            l10n.translationSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const ValueKey('translation-target-language'),
            initialValue: _targetLanguage,
            decoration: InputDecoration(
              labelText: l10n.targetLanguageLabel,
              helperText: l10n.targetLanguageHint,
              border: const OutlineInputBorder(),
            ),
            items: [
              if (!_translationLanguages.any(
                (language) => language.value == _targetLanguage,
              ))
                DropdownMenuItem<String>(
                  value: _targetLanguage,
                  child: Text(_targetLanguage),
                ),
              for (final language in _translationLanguages)
                DropdownMenuItem<String>(
                  value: language.value,
                  child: Text(language.name),
                ),
            ],
            onChanged: (language) {
              if (language != null) setState(() => _targetLanguage = language);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.sendDirectly),
            subtitle: Text(l10n.sendDirectlyHint),
            value: _sendDirectly,
            onChanged: (value) => setState(() => _sendDirectly = value),
          ),
          if (chatId != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.autoIncoming),
              subtitle: Text(l10n.autoIncomingHint),
              value: _autoTranslateIncoming,
              onChanged: (value) =>
                  setState(() => _autoTranslateIncoming = value),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? l10n.starting : l10n.saveSettings),
          ),
          const SizedBox(height: 28),
          Text(
            l10n.subscriptionSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          SubscriptionOverviewCard(
            overview: widget.subscription,
            refreshing: _refreshing,
            onRefresh: widget.onRefreshSubscription == null
                ? null
                : _refreshSubscription,
          ),
          if (widget.onOpenPaymentPurchase != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: widget.onOpenPaymentPurchase,
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(l10n.buyPackage),
            ),
          ],
          if (widget.onOpenSupportTelegram != null ||
              widget.onOpenSupportEmail != null) ...[
            const SizedBox(height: 28),
            Text(
              l10n.supportRefund,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(l10n.refundPolicy),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.onOpenSupportTelegram != null)
                  OutlinedButton.icon(
                    key: const ValueKey('support-telegram'),
                    onPressed: () =>
                        _openSupport(widget.onOpenSupportTelegram!),
                    icon: const Icon(Icons.telegram),
                    label: Text(l10n.contactTelegram),
                  ),
                if (widget.onOpenSupportEmail != null)
                  OutlinedButton.icon(
                    key: const ValueKey('support-email'),
                    onPressed: () => _openSupport(widget.onOpenSupportEmail!),
                    icon: const Icon(Icons.email_outlined),
                    label: Text(l10n.contactEmail),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _save() async {
    final language = _targetLanguage;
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
        _showFeedback(appLocalizationsOf(context).settingsSaved);
      }
    } on Object {
      if (mounted) {
        _showFeedback(appLocalizationsOf(context).settingsSaveFailed);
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

  Future<void> _openSupport(Future<bool> Function() launcher) async {
    var opened = false;
    try {
      opened = await launcher();
    } on Object {
      // Only a safe local status is shown; platform error details stay hidden.
    }
    if (!opened && mounted) {
      _showFeedback(appLocalizationsOf(context).openAppFailed);
    }
  }

  void _showFeedback(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final compact = MediaQuery.sizeOf(context).width < 460;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          margin: compact ? const EdgeInsets.fromLTRB(24, 0, 24, 16) : null,
          width: compact ? null : 420,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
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
      return Card(
        child: ListTile(
          leading: Icon(Icons.info_outline),
          title: Text(appLocalizationsOf(context).subscriptionNotLoaded),
          subtitle: Text(appLocalizationsOf(context).backendSessionStatus),
        ),
      );
    }
    final active = value.active;
    final waiting = value.paidWaitingCapacity;
    final trial = value.trial;
    QuotaSnapshot? trialText;
    QuotaSnapshot? trialVoice;
    TrialDailyRequestSnapshot? dailyText;
    TrialDailyRequestSnapshot? dailyVoice;
    for (final quota in trial?.quotas ?? const <QuotaSnapshot>[]) {
      if (quota.kind == 'text_characters') trialText = quota;
      if (quota.kind == 'stt_seconds') trialVoice = quota;
    }
    for (final daily
        in trial?.dailyRequests ?? const <TrialDailyRequestSnapshot>[]) {
      if (daily.kind == 'text') dailyText = daily;
      if (daily.kind == 'voice') dailyVoice = daily;
    }
    final l10n = appLocalizationsOf(context);
    final trialTitle = switch (trial?.status) {
      'active' => l10n.freeTrialLabel,
      'eligible' => l10n.freeTrialAvailable,
      'expired' => l10n.freeTrialExpired,
      'exhausted' => l10n.freeTrialExhausted,
      _ => null,
    };
    final trialSubtitle =
        trialText == null ||
            trialVoice == null ||
            dailyText == null ||
            dailyVoice == null
        ? null
        : l10n.freeTrialUsage(
            trialText.remainingUnits.toString(),
            trialVoice.remainingUnits.toString(),
            dailyText.remainingRequests.toString(),
            dailyVoice.remainingRequests.toString(),
          );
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
                          ? trialTitle ?? l10n.aiInactive
                          : l10n.paymentWaitingCapacity
                    : l10n.activePlan(active.planCode),
              ),
              subtitle: Text(
                active == null
                    ? waiting.isEmpty
                          ? trialSubtitle ?? l10n.noActiveEntitlement
                          : l10n.paymentQueuePosition(
                              waiting.first.waitingPosition,
                            )
                    : l10n.quotaTypesAvailable(active.quotas.length),
              ),
            ),
            if (value.queued.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    appLocalizationsOf(context)
                        .queuedPlans(value.queued.length),
                  ),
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
                label: Text(appLocalizationsOf(context).refreshStatus),
              ),
          ],
        ),
      ),
    );
  }
}
