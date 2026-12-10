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

  @override
  void initState() {
    super.initState();
    _startSession();
  }

  void _startSession() {
    final generation = ++_sessionGeneration;
    final session = (widget.bootstrap ?? SanovabaseRuntimeBootstrap()).start();
    _session = session;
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
      _startSession();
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
      _startSession();
    });
  }

  Future<bool> _resetLocalTelegramAndRetry() async {
    try {
      await (widget.bootstrap ?? SanovabaseRuntimeBootstrap())
          .resetLocalTelegramSession();
      await _retryTelegramRuntime();
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _cancelQrLoginAndReturnToPhone(
    SanovabaseRuntimeSession session,
  ) async {
    if (_retryingRuntime || !mounted) return;
    await session.authorization.cancelQrCodeAuthentication();
    if (!mounted) return;
    final state = session.authorization.state.authorization;
    if (state is TelegramAuthorizationClosed ||
        state is TelegramAuthorizationClosing) {
      await _retryTelegramRuntime();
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
                      unawaited(session.composition.enableNotifications());
                      return SanovabaseApp(
                        composition: session.composition,
                        deepLinkListener: session.deepLinks,
                        applicationLanguage: session.applicationLanguage,
                        onUnlinked: () => unawaited(_restartAfterUnlink()),
                      );
                    }
                    return MaterialApp(
                      title: 'Sanovabase',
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
                      home: TelegramAuthorizationScreen(
                        controller: session.authorization,
                        applicationLanguage: session.applicationLanguage,
                        openExternalLink:
                            const UrlLauncherAuthorizationLauncher().open,
                        onRetry: () => unawaited(_retryTelegramRuntime()),
                        onBackToPhoneNumber: () =>
                            unawaited(_cancelQrLoginAndReturnToPhone(session)),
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
    title: 'Sanovabase',
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: ApplicationLanguageController.supportedLocales,
    localizationsDelegates: sanovabaseLocalizationsDelegates,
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
                              child: CircularProgressIndicator(strokeWidth: 2),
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
