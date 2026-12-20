import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/security/url_launcher_authorization_launcher.dart';
import '../features/auth/presentation/telegram_authorization_screen.dart';
import '../telegram/application/telegram_authorization_port.dart';
import '../telegram/infrastructure/tdlib_encryption_key_manager.dart';
import 'client_runtime_configuration.dart';
import 'sanovabase_app.dart';
import 'sanovabase_runtime_bootstrap.dart';
import 'application_language_controller.dart';
import 'telegram_account_registry.dart';
import '../telegram/domain/telegram_account_profile.dart';

import 'package:sanovabase_client/src/l10n/app_localizations_context.dart';
import 'package:sanovabase_client/src/l10n/generated/app_localizations.dart';

class SanovabaseRuntimeHost extends StatefulWidget {
  const SanovabaseRuntimeHost({super.key, this.bootstrap});

  final SanovabaseRuntimeBootstrap? bootstrap;

  @override
  State<SanovabaseRuntimeHost> createState() => _SanovabaseRuntimeHostState();
}

final class _SanovabaseRuntimeHostState extends State<SanovabaseRuntimeHost> {
  Future<SanovabaseRuntimeSession>? _session;
  SanovabaseRuntimeSession? _resolvedSession;
  int _sessionGeneration = 0;
  bool _retryingRuntime = false;
  bool _restartingAfterUnlink = false;
  TelegramAccountRegistrySnapshot _accounts =
      const TelegramAccountRegistrySnapshot.empty();
  String? _activeAccountKey;
  int _registeredGeneration = -1;

  @override
  void initState() {
    super.initState();
    unawaited(_startSession());
  }

  Future<void> _startSession({String? accountKey}) async {
    final bootstrap = widget.bootstrap ?? SanovabaseRuntimeBootstrap();
    try {
      _accounts = await bootstrap.loadAccountRegistry().timeout(
        const Duration(seconds: 10),
      );
    } on Object {
      debugPrint(
        '[Crossgram startup] account registry unavailable; continuing',
      );
      _accounts = const TelegramAccountRegistrySnapshot.empty();
    }
    _activeAccountKey = accountKey ?? _accounts.activeAccountKey;
    final storageAccountKey = _activeAccountKey == null
        ? null
        : _accounts.storageAccountKeyFor(_activeAccountKey!);
    final generation = ++_sessionGeneration;
    final session = bootstrap.start(accountKey: storageAccountKey);
    if (!mounted) {
      unawaited(session.then((value) => value.close()));
      return;
    }
    setState(() {
      _session = session;
    });
    unawaited(_resolveSession(session, generation));
  }

  Future<void> _resolveSession(
    Future<SanovabaseRuntimeSession> session,
    int generation,
  ) async {
    try {
      final value = await session;
      if (!mounted || generation != _sessionGeneration) {
        await value.close();
        return;
      }
      _resolvedSession = value;
    } on Object {
      // FutureBuilder owns the user-visible fail-closed error state.
    }
  }

  Future<void> _restartAfterUnlink() async {
    if (_restartingAfterUnlink || !mounted) return;
    _restartingAfterUnlink = true;
    final oldSession = _resolvedSession;
    try {
      await oldSession?.composition.secrets.resetBackendOnboardingPrompted();
    } on Object {
      // Unlink cleanup is already complete; this marker only controls UX.
    }
    try {
      await oldSession?.composition.clearNotifications();
    } on Object {
      // Notification cleanup must not block returning to the login screen.
    }
    _resolvedSession = null;
    setState(() {
      _session = null;
      _sessionGeneration++;
    });
    // Let FutureBuilder/AnimatedBuilder detach from the old session's
    // ChangeNotifiers before close() disposes their controllers.
    await WidgetsBinding.instance.endOfFrame;
    try {
      await oldSession?.close();
    } on Object {
      // Start a fresh authorization flow even if stale native shutdown failed.
    }
    if (!mounted) return;
    setState(() {
      _restartingAfterUnlink = false;
      unawaited(_startSession());
    });
  }

  Future<void> _retryTelegramRuntime() async {
    if (_retryingRuntime || !mounted) return;
    _retryingRuntime = true;
    final oldSession = _resolvedSession;
    _resolvedSession = null;
    setState(() {
      _session = null;
      _sessionGeneration++;
    });
    // The auth screen listens to the controller until this frame removes it.
    // Disposing the session before then makes Flutter rebuild with a disposed
    // Listenable and cascades into framework/build-scope assertions.
    await WidgetsBinding.instance.endOfFrame;
    try {
      await oldSession?.close();
    } on Object {
      // Continue with a fresh runtime even if stale native cleanup reports an error.
    }
    if (!mounted) return;
    setState(() {
      _retryingRuntime = false;
      unawaited(_startSession(accountKey: _activeAccountKey));
    });
  }

  Future<void> _switchAccount(String accountKey) async {
    if (_retryingRuntime ||
        _restartingAfterUnlink ||
        accountKey == _activeAccountKey) {
      return;
    }
    final bootstrap = widget.bootstrap ?? SanovabaseRuntimeBootstrap();
    final isPending = accountKey.startsWith('pending-');
    if (!isPending) await bootstrap.activateAccount(accountKey);
    _retryingRuntime = true;
    final oldSession = _resolvedSession;
    _resolvedSession = null;
    setState(() {
      _session = null;
      _sessionGeneration++;
    });
    await WidgetsBinding.instance.endOfFrame;
    try {
      await oldSession?.close();
    } on Object {
      // The selected runtime still gets a clean bootstrap attempt.
    }
    if (!mounted) return;
    _activeAccountKey = accountKey;
    _retryingRuntime = false;
    unawaited(_startSession(accountKey: accountKey));
  }

  Future<void> _addAccount() async {
    final pendingKey = 'pending-${DateTime.now().microsecondsSinceEpoch}';
    await _switchAccount(pendingKey);
  }

  Future<void> _registerReadyAccount(SanovabaseRuntimeSession session) async {
    try {
      final account = await session.composition.telegramClient.getMe();
      final accountKey = TelegramAccountRegistry.accountKeyForUserId(
        account.userId,
      );
      final profile = TelegramAccountProfile(
        accountKey: accountKey,
        userId: account.userId,
        displayName: account.displayName,
        // A legacy runtime has no account key until getMe() succeeds. Promote
        // it to the canonical account namespace immediately after discovery.
        storageAccountKey: accountKey,
        lastUsedAt: DateTime.now().toUtc(),
      );
      await session.composition.namespacePreferencesForAccount(accountKey);
      final bootstrap = widget.bootstrap ?? SanovabaseRuntimeBootstrap();
      _accounts = await bootstrap.registerAccount(profile, makeActive: true);
      _activeAccountKey = accountKey;
      if (mounted) setState(() {});
    } on Object {
      // Registry metadata must never block the authenticated chat runtime.
    }
  }

  Future<bool> _resetLocalTelegramAndRetry() async {
    try {
      await (widget.bootstrap ?? SanovabaseRuntimeBootstrap())
          .resetLocalTelegramSession(
            accountKey: _activeAccountKey == null
                ? null
                : _accounts.storageAccountKeyFor(_activeAccountKey!),
          );
      await _retryTelegramRuntime();
      return true;
    } on Object {
      return false;
    }
  }

  @override
  void dispose() {
    final session = _resolvedSession;
    if (session != null) {
      unawaited(session.close());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessionFuture = _session;
    // A retry replaces the complete runtime session, including its nested
    // MaterialApp/Localizations trees. Give each generation a fresh subtree so
    // inherited-widget dependents from the disposed session cannot be notified
    // after they have been detached.
    return KeyedSubtree(
      key: ValueKey<int>(_sessionGeneration),
      child: sessionFuture == null
          ? const _BootstrapStatusApp()
          : FutureBuilder<SanovabaseRuntimeSession>(
              future: sessionFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _BootstrapStatusApp(
                    errorCode: _safeErrorCode(snapshot.error),
                    locale: _safeErrorLocale(snapshot.error),
                    onReconnectTelegram: _resetLocalTelegramAndRetry,
                  );
                }
                final session = snapshot.data;
                if (session == null) {
                  return const _BootstrapStatusApp();
                }
                return AnimatedBuilder(
                  animation: Listenable.merge([
                    session.authorization,
                    session.applicationLanguage,
                  ]),
                  builder: (context, _) {
                    final state = session.authorization.state.authorization;
                    if (state is TelegramAuthorizationReady) {
                      if (_registeredGeneration != _sessionGeneration) {
                        _registeredGeneration = _sessionGeneration;
                        unawaited(_registerReadyAccount(session));
                      }
                      unawaited(session.composition.enableNotifications());
                      return SanovabaseApp(
                        composition: session.composition,
                        deepLinkListener: session.deepLinks,
                        applicationLanguage: session.applicationLanguage,
                        onUnlinked: () => unawaited(_restartAfterUnlink()),
                        accounts: _accounts.accounts,
                        activeAccountKey: _activeAccountKey,
                        onSwitchAccount: _switchAccount,
                        onAddAccount: () => unawaited(_addAccount()),
                      );
                    }
                    return MaterialApp(
                      title: 'Crossgram',
                      debugShowCheckedModeBanner: false,
                      locale: session.applicationLanguage.locale,
                      supportedLocales:
                          ApplicationLanguageController.supportedLocales,
                      localizationsDelegates: sanovabaseLocalizationsDelegates,
                      theme: ThemeData(
                        colorScheme: ColorScheme.fromSeed(
                          seedColor: const Color(0xFF2AABEE),
                          surface: const Color(0xFFF4F4F4),
                        ),
                        scaffoldBackgroundColor: const Color(0xFFF4F4F4),
                        appBarTheme: const AppBarTheme(
                          backgroundColor: Color(0xFFF4F4F4),
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          scrolledUnderElevation: 0,
                        ),
                        useMaterial3: true,
                      ),
                      darkTheme: ThemeData(
                        brightness: Brightness.dark,
                        colorScheme: ColorScheme.fromSeed(
                          seedColor: const Color(0xFF2AABEE),
                          brightness: Brightness.dark,
                          surface: const Color(0xFF17212B),
                        ),
                        scaffoldBackgroundColor: const Color(0xFF0E1621),
                        appBarTheme: const AppBarTheme(
                          backgroundColor: Color(0xFF17212B),
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          scrolledUnderElevation: 0,
                          foregroundColor: Color(0xFFE8F1F8),
                        ),
                        inputDecorationTheme: const InputDecorationTheme(
                          filled: true,
                          fillColor: Color(0xFF22303C),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                            borderSide: BorderSide(
                              color: Color(0xFF2AABEE),
                              width: 1.2,
                            ),
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        useMaterial3: true,
                      ),
                      themeMode: ThemeMode.system,
                      home: TelegramAuthorizationScreen(
                        controller: session.authorization,
                        applicationLanguage: session.applicationLanguage,
                        openExternalLink:
                            const UrlLauncherAuthorizationLauncher().open,
                        onRetry: () => unawaited(_retryTelegramRuntime()),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  static String _safeErrorCode(Object? error) => switch (error) {
    SanovabaseRuntimeBootstrapFailure(:final code) => code,
    ClientConfigurationException(:final code) => code,
    TdlibEncryptionKeyException(:final code) => 'tdlib_key_$code',
    _ => 'runtime_unavailable',
  };

  static Locale _safeErrorLocale(Object? error) =>
      error is SanovabaseRuntimeBootstrapFailure
      ? error.locale
      : const Locale('en');
}

class _BootstrapStatusApp extends StatelessWidget {
  const _BootstrapStatusApp({
    this.errorCode,
    this.locale = const Locale('en'),
    this.onReconnectTelegram,
  });

  final String? errorCode;
  final Locale locale;
  final Future<bool> Function()? onReconnectTelegram;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Crossgram',
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: ApplicationLanguageController.supportedLocales,
    localizationsDelegates: sanovabaseLocalizationsDelegates,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2AABEE),
        surface: const Color(0xFFF4F4F4),
      ),
      scaffoldBackgroundColor: const Color(0xFFF4F4F4),
      useMaterial3: true,
    ),
    darkTheme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2AABEE),
        brightness: Brightness.dark,
        surface: const Color(0xFF17212B),
      ),
      scaffoldBackgroundColor: const Color(0xFF0E1621),
      useMaterial3: true,
    ),
    themeMode: ThemeMode.system,
    home: _BootstrapStatusPage(
      errorCode: errorCode,
      onReconnectTelegram: onReconnectTelegram,
    ),
  );
}

final class _BootstrapStatusPage extends StatefulWidget {
  const _BootstrapStatusPage({this.errorCode, this.onReconnectTelegram});

  final String? errorCode;
  final Future<bool> Function()? onReconnectTelegram;

  @override
  State<_BootstrapStatusPage> createState() => _BootstrapStatusPageState();
}

final class _BootstrapStatusPageState extends State<_BootstrapStatusPage> {
  bool _working = false;
  bool _recoveryFailed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final keyMissing =
        widget.errorCode ==
        'tdlib_key_stored_key_missing_for_existing_database';
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.telegram, size: 56),
                  const SizedBox(height: 20),
                  Text(
                    widget.errorCode == null
                        ? l10n.starting
                        : keyMissing
                        ? l10n.telegramSessionRecoveryTitle
                        : l10n.loginGenericError,
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  if (widget.errorCode != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      keyMissing
                          ? l10n.telegramSessionRecoveryMessage
                          : _genericMessage(l10n),
                      key: const ValueKey('runtime-bootstrap-error'),
                      textAlign: TextAlign.center,
                    ),
                    if (keyMissing && widget.onReconnectTelegram != null) ...[
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _working ? null : _confirmReconnect,
                        icon: _working
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: Text(
                          _working ? l10n.starting : l10n.reconnectTelegram,
                        ),
                      ),
                      if (_recoveryFailed) ...[
                        const SizedBox(height: 12),
                        Text(
                          l10n.telegramSessionRecoveryFailed,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ] else ...[
                    const SizedBox(height: 20),
                    const CircularProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReconnect() async {
    final l10n = appLocalizationsOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.telegramSessionRecoveryTitle),
        content: Text(l10n.telegramSessionRecoveryConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.continueButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _working = true;
      _recoveryFailed = false;
    });
    final success = await widget.onReconnectTelegram!.call();
    if (!mounted) return;
    setState(() {
      _working = false;
      _recoveryFailed = !success;
    });
  }

  String _genericMessage(AppLocalizations l10n) => l10n.runtimeCouldNotStart;
}
