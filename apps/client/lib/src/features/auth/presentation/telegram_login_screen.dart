import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/security/telegram_login_coordinator.dart';
import '../../../app/application_language_controller.dart';
import '../application/telegram_login_presenter.dart';
import 'telegram_authorization_screen.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Crossgram backend OAuth onboarding.
///
/// This screen must only be opened after the local Telegram/TDLib
/// authorization flow has completed. Telegram account onboarding is owned by
/// [TelegramAuthorizationScreen] and does not depend on this screen.
class TelegramLoginScreen extends StatefulWidget {
  const TelegramLoginScreen({
    super.key,
    required this.presenter,
    this.onAuthenticated,
    this.startImmediately = false,
    this.applicationLanguage,
  });

  final TelegramLoginPresenter presenter;
  final Future<void> Function()? onAuthenticated;
  final bool startImmediately;
  final ApplicationLanguageController? applicationLanguage;

  @override
  State<TelegramLoginScreen> createState() => _TelegramLoginScreenState();
}

class _TelegramLoginScreenState extends State<TelegramLoginScreen> {
  bool _handledAuthentication = false;

  @override
  void initState() {
    super.initState();
    widget.presenter.addListener(_changed);
    if (widget.startImmediately) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.presenter.state.phase == TelegramLoginPhase.idle) {
          unawaited(widget.presenter.start());
        }
      });
    }
  }

  @override
  void didUpdateWidget(TelegramLoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.presenter != widget.presenter) {
      oldWidget.presenter.removeListener(_changed);
      widget.presenter.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.presenter.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (widget.presenter.state.phase == TelegramLoginPhase.authenticated &&
        !_handledAuthentication) {
      _handledAuthentication = true;
      unawaited(_finishAuthentication());
    }
  }

  Future<void> _finishAuthentication() async {
    try {
      await widget.onAuthenticated?.call();
    } on Object {
      // Login already succeeded. Backend metadata can be retried from the
      // connected shell without misreporting authentication as failed.
    }
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.presenter.state;
    final l10n = appLocalizationsOf(context);
    final busy =
        state.phase == TelegramLoginPhase.starting ||
        state.phase == TelegramLoginPhase.completing;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.connectService),
        actions: [
          if (widget.applicationLanguage != null) _languageMenu(context),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.telegram, size: 56),
                const SizedBox(height: 20),
                Text(
                  _headline(state.phase, l10n),
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  _description(state.phase, l10n),
                  textAlign: TextAlign.center,
                ),
                if (busy) ...[
                  const SizedBox(height: 20),
                  const CircularProgressIndicator(),
                ],
                if (state.errorCode != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    l10n.loginGenericError,
                    key: const ValueKey('login-error'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                if (!busy && state.phase != TelegramLoginPhase.authenticated)
                  FilledButton.icon(
                    onPressed:
                        state.phase == TelegramLoginPhase.awaitingCallback
                        ? null
                        : widget.presenter.start,
                    icon: const Icon(Icons.open_in_browser),
                    label: Text(l10n.continueButton),
                  ),
                if (state.phase == TelegramLoginPhase.awaitingCallback) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: widget.presenter.cancel,
                    child: Text(l10n.cancel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _headline(TelegramLoginPhase phase, AppLocalizations l10n) =>
      switch (phase) {
        TelegramLoginPhase.idle => l10n.connectService,
        TelegramLoginPhase.starting => l10n.starting,
        TelegramLoginPhase.awaitingCallback => l10n.backendAwaitingApproval,
        TelegramLoginPhase.completing => l10n.starting,
        TelegramLoginPhase.authenticated => l10n.connectService,
        TelegramLoginPhase.cancelled => l10n.cancel,
        TelegramLoginPhase.failed => l10n.loginGenericError,
      };

  Widget _languageMenu(BuildContext context) => PopupMenuButton<String>(
    tooltip: appLocalizationsOf(context).appLanguage,
    initialValue: widget.applicationLanguage!.language.tag,
    onSelected: (tag) => widget.applicationLanguage!.setLanguage(tag),
    itemBuilder: (context) => [
      for (final language in ApplicationLanguageController.languages)
        PopupMenuItem<String>(
          value: language.tag,
          child: Text(language.nativeName),
        ),
    ],
    icon: const Icon(Icons.language),
  );

  static String _description(TelegramLoginPhase phase, AppLocalizations l10n) =>
      switch (phase) {
        TelegramLoginPhase.awaitingCallback => l10n.verifyOtherDevice,
        TelegramLoginPhase.authenticated => l10n.connectService,
        _ => l10n.backendConnectDescription,
      };
}
