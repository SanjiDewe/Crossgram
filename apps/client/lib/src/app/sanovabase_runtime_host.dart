import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/security/url_launcher_authorization_launcher.dart';
import '../features/auth/presentation/telegram_authorization_screen.dart';
import '../telegram/application/telegram_authorization_port.dart';
import 'client_runtime_configuration.dart';
import 'sanovabase_app.dart';
import 'sanovabase_runtime_bootstrap.dart';
import 'application_language_controller.dart';

import 'package:sanovabase_client/src/l10n/generated/app_localizations.dart';

class SanovabaseRuntimeHost extends StatefulWidget {
  const SanovabaseRuntimeHost({super.key, this.bootstrap});

  final SanovabaseRuntimeBootstrap? bootstrap;

  @override
  State<SanovabaseRuntimeHost> createState() => _SanovabaseRuntimeHostState();
}

final class _SanovabaseRuntimeHostState extends State<SanovabaseRuntimeHost> {
  late final Future<SanovabaseRuntimeSession> _session;
  SanovabaseRuntimeSession? _resolvedSession;

  @override
  void initState() {
    super.initState();
    _session = (widget.bootstrap ?? SanovabaseRuntimeBootstrap()).start();
    unawaited(_resolveSession());
  }

  Future<void> _resolveSession() async {
    try {
      final value = await _session;
      if (!mounted) {
        await value.close();
        return;
      }
      _resolvedSession = value;
    } on Object {
      // FutureBuilder owns the user-visible fail-closed error state.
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
  Widget build(BuildContext context) => FutureBuilder<SanovabaseRuntimeSession>(
    future: _session,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _BootstrapStatusApp(errorCode: _safeErrorCode(snapshot.error));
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
            return SanovabaseApp(
              composition: session.composition,
              deepLinkListener: session.deepLinks,
              applicationLanguage: session.applicationLanguage,
            );
          }
          return MaterialApp(
            title: 'Sanovabase',
            debugShowCheckedModeBanner: false,
            locale: session.applicationLanguage.locale,
            supportedLocales: ApplicationLanguageController.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF2AABEE),
              ),
              useMaterial3: true,
            ),
            home: TelegramAuthorizationScreen(
              controller: session.authorization,
              applicationLanguage: session.applicationLanguage,
              openExternalLink: const UrlLauncherAuthorizationLauncher().open,
            ),
          );
        },
      );
    },
  );

  static String _safeErrorCode(Object? error) => switch (error) {
    ClientConfigurationException(:final code) => code,
    _ => 'runtime_unavailable',
  };
}

class _BootstrapStatusApp extends StatelessWidget {
  const _BootstrapStatusApp({this.errorCode});

  final String? errorCode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sanovabase',
    debugShowCheckedModeBanner: false,
    locale: const Locale('en'),
    supportedLocales: ApplicationLanguageController.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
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
                  errorCode == null
                      ? 'Menyiapkan Sanovabase…'
                      : 'Runtime belum dapat dimulai',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                if (errorCode != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _message(errorCode!),
                    key: const ValueKey('runtime-bootstrap-error'),
                    textAlign: TextAlign.center,
                  ),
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

  static String _message(String code) => switch (code) {
    'telegram_credentials_missing' =>
      'Telegram API ID dan API hash belum diberikan melalui dart-define.',
    'backend_url_invalid' =>
      'Backend URL tidak valid untuk environment yang dipilih.',
    'redirect_url_invalid' => 'Callback URL Sanovabase tidak valid.',
    _ => 'Periksa konfigurasi runtime dan pastikan library TDLib resmi sudah dipaketkan untuk platform ini.',
  };
}
