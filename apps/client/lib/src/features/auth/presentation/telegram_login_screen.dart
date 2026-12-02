import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/security/telegram_login_coordinator.dart';
import '../application/telegram_login_presenter.dart';

class TelegramLoginScreen extends StatefulWidget {
  const TelegramLoginScreen({
    super.key,
    required this.presenter,
    this.onAuthenticated,
  });

  final TelegramLoginPresenter presenter;
  final Future<void> Function()? onAuthenticated;

  @override
  State<TelegramLoginScreen> createState() => _TelegramLoginScreenState();
}

class _TelegramLoginScreenState extends State<TelegramLoginScreen> {
  bool _handledAuthentication = false;

  @override
  void initState() {
    super.initState();
    widget.presenter.addListener(_changed);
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
    final busy =
        state.phase == TelegramLoginPhase.starting ||
        state.phase == TelegramLoginPhase.completing;
    return Scaffold(
      appBar: AppBar(title: const Text('Hubungkan Telegram')),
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
                  _headline(state.phase),
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(_description(state.phase), textAlign: TextAlign.center),
                if (busy) ...[
                  const SizedBox(height: 20),
                  const CircularProgressIndicator(),
                ],
                if (state.errorCode != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _safeError(state.errorCode!),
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
                    label: const Text('Lanjutkan dengan Telegram'),
                  ),
                if (state.phase == TelegramLoginPhase.awaitingCallback) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: widget.presenter.cancel,
                    child: const Text('Batalkan'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _headline(TelegramLoginPhase phase) => switch (phase) {
    TelegramLoginPhase.idle => 'Masuk dengan akun Telegram Anda',
    TelegramLoginPhase.starting => 'Menyiapkan login aman…',
    TelegramLoginPhase.awaitingCallback => 'Selesaikan login di browser',
    TelegramLoginPhase.completing => 'Memverifikasi akun dan perangkat…',
    TelegramLoginPhase.authenticated => 'Telegram berhasil dihubungkan',
    TelegramLoginPhase.cancelled => 'Login dibatalkan',
    TelegramLoginPhase.failed => 'Login belum berhasil',
  };

  static String _description(TelegramLoginPhase phase) => switch (phase) {
    TelegramLoginPhase.awaitingCallback =>
      'Kembali ke Sanovabase setelah Telegram menyelesaikan otorisasi.',
    TelegramLoginPhase.authenticated =>
      'Identitas Telegram dan perangkat telah diverifikasi backend.',
    _ => 'Sanovabase membuka otorisasi Telegram di browser. Session Telegram tetap lokal di perangkat.',
  };

  static String _safeError(String code) => switch (code) {
    'authorization_launch_failed' => 'Browser tidak dapat dibuka. Coba lagi.',
    'authorization_denied' => 'Otorisasi Telegram dibatalkan atau ditolak.',
    'login_attempt_expired' ||
    'device_challenge_expired' => 'Sesi login kedaluwarsa. Mulai kembali.',
    'telegram_identity_mismatch' =>
      'Akun Telegram lokal tidak cocok dengan akun yang diotorisasi.',
    _ => 'Login gagal dengan aman. Silakan coba kembali.',
  };
}
