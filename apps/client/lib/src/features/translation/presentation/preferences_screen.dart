import 'package:material_ui/material_ui.dart';

import 'dart:math' as math;

import '../../chat/domain/chat_id.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../application/translation_preferences.dart';
import '../domain/translation_language_catalog.dart';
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
    this.onThemeModeChanged,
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
  final VoidCallback? onThemeModeChanged;
  final Future<bool> Function()? onOpenSupportTelegram;
  final Future<bool> Function()? onOpenSupportEmail;
  final VoidCallback? onOpenPaymentPurchase;

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  late String _targetLanguage;
  late bool _sendDirectly;
  late bool _autoplayVideo;
  late bool _autoDownloadWifi;
  late bool _autoDownloadCellular;
  late int _autoDownloadWifiLimitMb;
  late CrossgramThemeMode _themeMode;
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
    _targetLanguage = switch (storedLanguage) {
      'Indonesia' => 'Indonesian',
      'Traditional Chinese (Hong Kong)' ||
      'Traditional Chinese (Taiwan)' => 'Traditional Chinese',
      _ => storedLanguage,
    };
    _sendDirectly = widget.preferences.sendDirectly;
    _autoplayVideo = widget.preferences.autoplayVideo;
    _autoDownloadWifi = widget.preferences.autoDownloadWifi;
    _autoDownloadCellular = widget.preferences.autoDownloadCellular;
    _autoDownloadWifiLimitMb = widget.preferences.autoDownloadWifiLimitMb;
    _themeMode = widget.preferences.themeMode;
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
          InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.targetLanguageLabel,
              helperText: l10n.targetLanguageHint,
              border: const OutlineInputBorder(),
            ),
            child: InkWell(
              key: const ValueKey('translation-target-language'),
              onTap: _chooseTranslationLanguage,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(_targetLanguage)),
                    const Icon(Icons.search),
                  ],
                ),
              ),
            ),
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
          if (chatId == null) ...[
            const SizedBox(height: 24),
            Text(
              l10n.mediaSection,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.autoplayVideo),
              subtitle: Text(l10n.autoplayVideoHint),
              value: _autoplayVideo,
              onChanged: (value) => setState(() => _autoplayVideo = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.autoDownloadWifi),
              subtitle: Text(l10n.autoDownloadWifiHint),
              value: _autoDownloadWifi,
              onChanged: (value) => setState(() => _autoDownloadWifi = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.autoDownloadCellular),
              subtitle: Text(l10n.autoDownloadCellularHint),
              value: _autoDownloadCellular,
              onChanged: (value) =>
                  setState(() => _autoDownloadCellular = value),
            ),
            DropdownButtonFormField<int>(
              decoration: InputDecoration(
                labelText: l10n.autoDownloadLimit,
                helperText: l10n.autoDownloadLimitHint,
              ),
              initialValue: _autoDownloadWifiLimitMb,
              items: [5, 10, 25, 50, 100]
                  .map(
                    (value) => DropdownMenuItem<int>(
                      value: value,
                      child: Text('$value MB'),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _autoDownloadWifiLimitMb = value);
                }
              },
            ),
          ],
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
          const SizedBox(height: 28),
          Text(
            l10n.appearanceSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CrossgramThemeMode>(
            key: const ValueKey('crossgram-theme-mode'),
            decoration: InputDecoration(labelText: l10n.themeModeLabel),
            initialValue: _themeMode,
            items: [
              DropdownMenuItem(
                value: CrossgramThemeMode.system,
                child: Text(l10n.themeModeSystem),
              ),
              DropdownMenuItem(
                value: CrossgramThemeMode.light,
                child: Text(l10n.themeModeLight),
              ),
              DropdownMenuItem(
                value: CrossgramThemeMode.dark,
                child: Text(l10n.themeModeDark),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _themeMode = value);
            },
          ),
          const SizedBox(height: 28),
          Text(
            l10n.aboutSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(l10n.appTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.developedBySanovabase),
        ],
      ),
    );
  }

  Future<void> _chooseTranslationLanguage() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final normalized = query.trim().toLowerCase();
            final results = translationLanguages
                .where((language) {
                  return normalized.isEmpty ||
                      language.name.toLowerCase().contains(normalized) ||
                      language.code.toLowerCase().contains(normalized);
                })
                .toList(growable: false);
            return AlertDialog(
              title: Text(appLocalizationsOf(context).targetLanguageLabel),
              content: SizedBox(
                width: 420,
                height: math.min(
                  520,
                  math.max(
                    220,
                    MediaQuery.sizeOf(context).height -
                        MediaQuery.viewInsetsOf(context).bottom -
                        180,
                  ),
                ),
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      onChanged: (value) => setDialogState(() => query = value),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: appLocalizationsOf(context).searchChatsHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final language = results[index];
                          return ListTile(
                            dense: true,
                            title: Text(language.name),
                            trailing: Text(language.code),
                            selected: language.name == _targetLanguage,
                            onTap: () =>
                                Navigator.of(context).pop(language.name),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (selected != null && mounted) {
      setState(() => _targetLanguage = selected);
    }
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
    widget.preferences.setThemeMode(_themeMode);
    widget.onThemeModeChanged?.call();
    if (chatId == null) {
      widget.preferences.setAutoplayVideo(_autoplayVideo);
      widget.preferences.setAutoDownloadWifi(_autoDownloadWifi);
      widget.preferences.setAutoDownloadCellular(_autoDownloadCellular);
      widget.preferences.setAutoDownloadWifiLimitMb(_autoDownloadWifiLimitMb);
    }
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
