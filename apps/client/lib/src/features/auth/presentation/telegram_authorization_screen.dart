import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_authorization_port.dart';
import '../application/telegram_authorization_controller.dart';
import '../../../app/application_language_controller.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/app_localizations_context.dart';

class TelegramAuthorizationScreen extends StatefulWidget {
  const TelegramAuthorizationScreen({
    super.key,
    required this.controller,
    this.applicationLanguage,
    this.openExternalLink,
  });

  final TelegramAuthorizationController controller;
  final ApplicationLanguageController? applicationLanguage;
  final Future<bool> Function(Uri link)? openExternalLink;

  @override
  State<TelegramAuthorizationScreen> createState() =>
      _TelegramAuthorizationScreenState();
}

class _TelegramAuthorizationScreenState
    extends State<TelegramAuthorizationScreen> {
  final _primary = TextEditingController();
  final _secondary = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(TelegramAuthorizationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      _clearInputs();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _primary.dispose();
    _secondary.dispose();
    super.dispose();
  }

  void _changed() {
    _clearInputs();
    setState(() {});
  }

  void _clearInputs() {
    _primary.clear();
    _secondary.clear();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.controller.state;
    final state = view.authorization;
    final l10n = appLocalizationsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(appLocalizationsOf(context).phoneConnectTitle),
        actions: [
          if (widget.applicationLanguage != null) _languageMenu(context),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.telegram, size: 56),
                  const SizedBox(height: 20),
                  Text(
                    _title(state, l10n),
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(_description(state, l10n), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  ..._fields(state),
                  if (view.errorCode != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _safeError(view.errorCode!, l10n),
                      key: const ValueKey('tdlib-authorization-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (view.busy ||
                      state is TelegramAuthorizationInitializing) ...[
                    const SizedBox(height: 20),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  ..._actions(state, busy: view.busy),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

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

  List<Widget> _fields(TelegramAuthorizationState state) {
    if (state is TelegramAuthorizationWaitRegistration) {
      return [
        TextField(
          key: const ValueKey('tdlib-first-name'),
          controller: _primary,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: appLocalizationsOf(context).firstName,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('tdlib-last-name'),
          controller: _secondary,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: appLocalizationsOf(context).lastName,
          ),
        ),
        if (state.termsOfServiceText.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(state.termsOfServiceText),
        ],
      ];
    }
    final field = switch (state) {
      TelegramAuthorizationWaitPhoneNumber() => (
        key: 'tdlib-phone',
        label: appLocalizationsOf(context).phoneNumber,
        obscure: false,
        keyboard: TextInputType.phone,
      ),
      TelegramAuthorizationWaitEmailAddress() => (
        key: 'tdlib-email',
        label: appLocalizationsOf(context).emailAddress,
        obscure: false,
        keyboard: TextInputType.emailAddress,
      ),
      TelegramAuthorizationWaitEmailCode() => (
        key: 'tdlib-email-code',
        label: appLocalizationsOf(context).emailCode,
        obscure: false,
        keyboard: TextInputType.number,
      ),
      TelegramAuthorizationWaitCode() => (
        key: 'tdlib-code',
        label: appLocalizationsOf(context).loginCode,
        obscure: false,
        keyboard: TextInputType.number,
      ),
      TelegramAuthorizationWaitPassword() => (
        key: 'tdlib-password',
        label: state.hint.isEmpty
            ? appLocalizationsOf(context).twoStepPassword
            : '${appLocalizationsOf(context).twoStepPassword} (${state.hint})',
        obscure: true,
        keyboard: TextInputType.visiblePassword,
      ),
      _ => null,
    };
    if (field == null) {
      return const [];
    }
    return [
      TextField(
        key: ValueKey(field.key),
        controller: _primary,
        obscureText: field.obscure,
        keyboardType: field.keyboard,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: field.label),
        onSubmitted: (_) => _submit(state),
      ),
    ];
  }

  List<Widget> _actions(
    TelegramAuthorizationState state, {
    required bool busy,
  }) {
    if (state is TelegramAuthorizationWaitOtherDevice) {
      return [
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: busy || widget.openExternalLink == null
              ? null
              : () => widget.openExternalLink!(state.link),
          icon: const Icon(Icons.open_in_new),
          label: Text(appLocalizationsOf(context).verifyOtherDevice),
        ),
        const SizedBox(height: 8),
        SelectableText(state.link.toString(), textAlign: TextAlign.center),
      ];
    }
    if (state is TelegramAuthorizationReady ||
        state is TelegramAuthorizationClosing ||
        state is TelegramAuthorizationClosed ||
        state is TelegramAuthorizationUnsupported ||
        state is TelegramAuthorizationFailure ||
        state is TelegramAuthorizationInitializing) {
      return const [];
    }
    return [
      const SizedBox(height: 20),
      FilledButton(
        onPressed: busy ? null : () => _submit(state),
        child: Text(
          state is TelegramAuthorizationWaitRegistration
              ? appLocalizationsOf(context).registrationTitle
              : appLocalizationsOf(context).continueButton,
        ),
      ),
      if (state is TelegramAuthorizationWaitPhoneNumber) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : widget.controller.requestQrCodeAuthentication,
          icon: const Icon(Icons.qr_code),
          label: Text(appLocalizationsOf(context).qrLogin),
        ),
      ],
    ];
  }

  Future<void> _submit(TelegramAuthorizationState state) async {
    final value = _primary.text;
    if (state is TelegramAuthorizationWaitPhoneNumber) {
      await widget.controller.submitPhoneNumber(value);
    } else if (state is TelegramAuthorizationWaitEmailAddress) {
      await widget.controller.submitEmailAddress(value);
    } else if (state is TelegramAuthorizationWaitEmailCode) {
      await widget.controller.submitEmailCode(value);
    } else if (state is TelegramAuthorizationWaitCode) {
      await widget.controller.submitAuthenticationCode(value);
    } else if (state is TelegramAuthorizationWaitPassword) {
      await widget.controller.submitPassword(value);
    } else if (state is TelegramAuthorizationWaitRegistration) {
      await widget.controller.registerUser(
        firstName: value,
        lastName: _secondary.text,
      );
    }
  }

  static String _title(
    TelegramAuthorizationState state,
    AppLocalizations l10n,
  ) => switch (state) {
    TelegramAuthorizationInitializing() => l10n.starting,
    TelegramAuthorizationWaitPhoneNumber() => l10n.phoneConnectTitle,
    TelegramAuthorizationWaitEmailAddress() => l10n.emailAddress,
    TelegramAuthorizationWaitEmailCode() => l10n.emailCode,
    TelegramAuthorizationWaitCode() => l10n.loginCode,
    TelegramAuthorizationWaitPassword() => l10n.twoStepPassword,
    TelegramAuthorizationWaitOtherDevice() => l10n.verifyOtherDevice,
    TelegramAuthorizationWaitRegistration() => l10n.registrationTitle,
    TelegramAuthorizationReady() => l10n.connectTelegram,
    TelegramAuthorizationClosing() => l10n.starting,
    TelegramAuthorizationClosed() => l10n.telegramNotConnected,
    TelegramAuthorizationUnsupported() => l10n.loginGenericError,
    TelegramAuthorizationFailure() => l10n.loginGenericError,
  };

  static String _description(
    TelegramAuthorizationState state,
    AppLocalizations l10n,
  ) => switch (state) {
    TelegramAuthorizationWaitOtherDevice() => l10n.verifyOtherDevice,
    TelegramAuthorizationWaitRegistration(:final minimumUserAge) =>
      '${l10n.registrationTitle}. Minimum age: $minimumUserAge.',
    TelegramAuthorizationUnsupported(:final tdlibState) =>
      '${l10n.loginGenericError}: $tdlibState',
    _ => l10n.phoneConnectTitle,
  };

  static String _safeError(String code, AppLocalizations l10n) {
    if (code == 'input_invalid') {
      return l10n.loginGenericError;
    }
    return l10n.loginGenericError;
  }
}
