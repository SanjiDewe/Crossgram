import 'package:country_code_picker/country_code_picker.dart';
// country_code_picker uses Flutter Material directly while this app uses the
// material_ui fork, so its search decoration must use Flutter's matching type.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter_material show InputDecoration;
import 'package:material_ui/material_ui.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
    this.onRetry,
  });

  final TelegramAuthorizationController controller;
  final ApplicationLanguageController? applicationLanguage;
  final Future<bool> Function(Uri link)? openExternalLink;
  final VoidCallback? onRetry;

  @override
  State<TelegramAuthorizationScreen> createState() =>
      _TelegramAuthorizationScreenState();
}

class _TelegramAuthorizationScreenState
    extends State<TelegramAuthorizationScreen> {
  final _primary = TextEditingController();
  final _secondary = TextEditingController();
  late String _selectedCountryCode;
  String? _phoneInputError;
  bool _showPhoneNumberForm = false;
  Type? _lastAuthorizationType;

  @override
  void initState() {
    super.initState();
    _selectedCountryCode =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode ?? 'ID';
    _lastAuthorizationType = widget.controller.state.authorization.runtimeType;
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(TelegramAuthorizationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      _clearInputs();
      _showPhoneNumberForm = false;
      _lastAuthorizationType =
          widget.controller.state.authorization.runtimeType;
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
    final authorization = widget.controller.state.authorization;
    if (authorization.runtimeType != _lastAuthorizationType) {
      _clearInputs();
      _lastAuthorizationType = authorization.runtimeType;
    }
    if (authorization is! TelegramAuthorizationWaitOtherDevice) {
      _showPhoneNumberForm = false;
    }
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
        leading: state is TelegramAuthorizationWaitOtherDevice
            ? IconButton(
                tooltip: l10n.usePhoneNumber,
                onPressed: view.busy
                    ? null
                    : () => setState(() => _showPhoneNumberForm = true),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        actions: [
          if (widget.applicationLanguage != null) _languageMenu(context),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                reverseDuration: const Duration(milliseconds: 160),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: .98, end: 1).animate(animation),
                    child: child,
                  ),
                ),
                child: Column(
                  key: ValueKey(state.runtimeType),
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
                    Text(
                      _description(state, l10n),
                      textAlign: TextAlign.center,
                    ),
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
                      if (view.errorCode!.startsWith('tdlib_')) ...[
                        const SizedBox(height: 6),
                        SelectableText(
                          view.errorCode!,
                          key: const ValueKey('tdlib-authorization-error-code'),
                          textAlign: TextAlign.center,
                        ),
                      ],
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
    if (state is TelegramAuthorizationWaitPhoneNumber ||
        (state is TelegramAuthorizationWaitOtherDevice &&
            _showPhoneNumberForm)) {
      final l10n = appLocalizationsOf(context);
      return [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CountryCodePicker(
                key: const ValueKey('tdlib-country-code-picker'),
                initialSelection: _selectedCountryCode,
                favorite: const ['ID', 'US', 'GB'],
                showFlag: true,
                showDropDownButton: true,
                headerText: l10n.selectCountry,
                dialogSize: const Size(420, 560),
                dialogItemPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 6,
                ),
                searchDecoration: flutter_material.InputDecoration(
                  hintText: l10n.searchCountry,
                ),
                onInit: (country) {
                  if (country?.code != null) {
                    _selectedCountryCode = country!.code!;
                  }
                },
                onChanged: (country) {
                  if (country.code != null) {
                    setState(() {
                      _selectedCountryCode = country.code!;
                      _phoneInputError = null;
                    });
                  }
                },
              ),
              Expanded(
                child: TextField(
                  key: const ValueKey('tdlib-phone'),
                  controller: _primary,
                  keyboardType: TextInputType.phone,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.phoneNumber,
                    border: InputBorder.none,
                    hintText: l10n.phoneNumberHint,
                  ),
                  onChanged: (_) {
                    if (_phoneInputError != null) {
                      setState(() => _phoneInputError = null);
                    }
                  },
                  onSubmitted: (_) => _submit(state),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.phoneNumberHelp,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (_phoneInputError != null) ...[
          const SizedBox(height: 6),
          Text(
            _phoneInputError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ];
    }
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
    if (state is TelegramAuthorizationFailure &&
        state.diagnosticCode == 'database_key_mismatch') {
      return const [];
    }
    if (state is TelegramAuthorizationFailure ||
        state is TelegramAuthorizationUnsupported) {
      return [
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: busy ? null : widget.onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(appLocalizationsOf(context).retry),
        ),
      ];
    }
    if (state is TelegramAuthorizationWaitOtherDevice) {
      if (_showPhoneNumberForm) {
        return [
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : () => _submit(state),
            child: Text(appLocalizationsOf(context).continueButton),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: busy
                ? null
                : () => setState(() => _showPhoneNumberForm = false),
            icon: const Icon(Icons.qr_code),
            label: Text(appLocalizationsOf(context).qrLogin),
          ),
        ];
      }
      return [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 240,
                    child: QrImageView(
                      key: const ValueKey('telegram-login-qr'),
                      data: state.link.toString(),
                      version: QrVersions.auto,
                      backgroundColor: Colors.white,
                      errorCorrectionLevel: QrErrorCorrectLevel.H,
                      semanticsLabel: appLocalizationsOf(context)
                          .qrScanInstruction,
                    ),
                  ),
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: Color(0xFF2AABEE),
                    child: Icon(Icons.telegram, color: Colors.white, size: 28),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          appLocalizationsOf(context).qrScanInstruction,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        TextButton(
          onPressed: busy
              ? null
              : () => setState(() => _showPhoneNumberForm = true),
          child: Text(appLocalizationsOf(context).usePhoneNumber),
        ),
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
        TextButton.icon(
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
    if (state is TelegramAuthorizationWaitPhoneNumber ||
        (state is TelegramAuthorizationWaitOtherDevice &&
            _showPhoneNumberForm)) {
      String formatted;
      try {
        formatted = _formatPhoneNumber(value);
      } on ArgumentError {
        if (mounted) {
          setState(() {
            _phoneInputError = appLocalizationsOf(context).invalidPhoneNumber;
          });
        }
        return;
      }
      setState(() => _phoneInputError = null);
      await widget.controller.submitPhoneNumber(formatted);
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

  String _formatPhoneNumber(String input) {
    final raw = input.trim();
    if (raw.isEmpty) {
      throw ArgumentError.value(
        input,
        'phoneNumber',
        'A phone number is required.',
      );
    }
    try {
      final country = IsoCode.values.firstWhere(
        (code) => code.name == _selectedCountryCode.toUpperCase(),
      );
      final number = PhoneNumber.parse(raw, callerCountry: country);
      if (!number.isValid()) {
        throw ArgumentError.value(
          input,
          'phoneNumber',
          'Invalid phone number.',
        );
      }
      return number.format(format: PhoneNumberFormat.e164);
    } on ArgumentError {
      rethrow;
    } on Object {
      throw ArgumentError.value(input, 'phoneNumber', 'Invalid phone number.');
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
    if (code == 'tdlib_database_key_mismatch') {
      return 'TDLib cannot open the local Telegram database because its stored '
          'encryption key does not match. Retry will not fix this. Preserve a '
          'backup of the local TDLib data first. Recovery requires restoring '
          'the matching key or resetting only the local TDLib database and '
          'key, then signing in to Telegram again. This screen has not deleted '
          'your local data.';
    }
    if (code == 'input_invalid') {
      return l10n.loginGenericError;
    }
    return l10n.loginGenericError;
  }
}
