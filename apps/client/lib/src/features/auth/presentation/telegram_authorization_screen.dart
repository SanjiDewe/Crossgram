import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_authorization_port.dart';
import '../application/telegram_authorization_controller.dart';

class TelegramAuthorizationScreen extends StatefulWidget {
  const TelegramAuthorizationScreen({
    super.key,
    required this.controller,
    this.openExternalLink,
  });

  final TelegramAuthorizationController controller;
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
    return Scaffold(
      appBar: AppBar(title: const Text('Hubungkan sesi Telegram lokal')),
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
                    _title(state),
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(_description(state), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  ..._fields(state),
                  if (view.errorCode != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _safeError(view.errorCode!),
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

  List<Widget> _fields(TelegramAuthorizationState state) {
    if (state is TelegramAuthorizationWaitRegistration) {
      return [
        TextField(
          key: const ValueKey('tdlib-first-name'),
          controller: _primary,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Nama depan'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('tdlib-last-name'),
          controller: _secondary,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Nama belakang'),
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
        label: 'Nomor telepon Telegram',
        obscure: false,
        keyboard: TextInputType.phone,
      ),
      TelegramAuthorizationWaitEmailAddress() => (
        key: 'tdlib-email',
        label: 'Alamat email',
        obscure: false,
        keyboard: TextInputType.emailAddress,
      ),
      TelegramAuthorizationWaitEmailCode() => (
        key: 'tdlib-email-code',
        label: 'Kode email',
        obscure: false,
        keyboard: TextInputType.number,
      ),
      TelegramAuthorizationWaitCode() => (
        key: 'tdlib-code',
        label: 'Kode autentikasi Telegram',
        obscure: false,
        keyboard: TextInputType.number,
      ),
      TelegramAuthorizationWaitPassword() => (
        key: 'tdlib-password',
        label: state.hint.isEmpty
            ? 'Password verifikasi dua langkah'
            : 'Password (${state.hint})',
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
          label: const Text('Konfirmasi di perangkat lain'),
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
              ? 'Setujui dan daftarkan'
              : 'Lanjutkan',
        ),
      ),
      if (state is TelegramAuthorizationWaitPhoneNumber) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : widget.controller.requestQrCodeAuthentication,
          icon: const Icon(Icons.qr_code),
          label: const Text('Gunakan QR dari perangkat lain'),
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

  static String _title(TelegramAuthorizationState state) => switch (state) {
    TelegramAuthorizationInitializing() => 'Menyiapkan TDLib…',
    TelegramAuthorizationWaitPhoneNumber() => 'Masukkan nomor Telegram',
    TelegramAuthorizationWaitEmailAddress() => 'Masukkan email Telegram',
    TelegramAuthorizationWaitEmailCode() => 'Masukkan kode dari email',
    TelegramAuthorizationWaitCode() => 'Masukkan kode Telegram',
    TelegramAuthorizationWaitPassword() => 'Verifikasi dua langkah',
    TelegramAuthorizationWaitOtherDevice() => 'Konfirmasi perangkat',
    TelegramAuthorizationWaitRegistration() => 'Selesaikan pendaftaran',
    TelegramAuthorizationReady() => 'Sesi Telegram siap',
    TelegramAuthorizationClosing() => 'Menutup sesi Telegram…',
    TelegramAuthorizationClosed() => 'Sesi Telegram ditutup',
    TelegramAuthorizationUnsupported() => 'State TDLib belum didukung',
    TelegramAuthorizationFailure() => 'Autentikasi belum berhasil',
  };

  static String _description(
    TelegramAuthorizationState state,
  ) => switch (state) {
    TelegramAuthorizationWaitOtherDevice() =>
      'Buka tautan aman ini pada perangkat Telegram yang sudah aktif.',
    TelegramAuthorizationWaitRegistration(:final minimumUserAge) =>
      'Dengan melanjutkan, Anda menyetujui ketentuan Telegram. Usia minimum: $minimumUserAge.',
    TelegramAuthorizationUnsupported(:final tdlibState) =>
      'TDLib mengirim state yang belum dikenali: $tdlibState.',
    _ => 'OTP dan password dikirim langsung ke TDLib lokal dan tidak pernah dikirim ke backend Sanovabase.',
  };

  static String _safeError(String code) {
    if (code == 'input_invalid') {
      return 'Input tidak valid atau masih kosong.';
    }
    if (code.startsWith('tdlib_')) {
      return 'Telegram menolak permintaan autentikasi. Periksa input dan coba kembali.';
    }
    return 'Permintaan autentikasi gagal dengan aman. Silakan coba kembali.';
  }
}
