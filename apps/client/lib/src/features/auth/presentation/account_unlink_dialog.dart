import 'package:material_ui/material_ui.dart';

import '../application/account_unlink_controller.dart';

Future<AccountUnlinkResult?> showAccountUnlinkDialog({
  required BuildContext context,
  required AccountUnlinkPort unlink,
}) {
  return showDialog<AccountUnlinkResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AccountUnlinkDialog(unlink: unlink),
  );
}

final class AccountUnlinkDialog extends StatefulWidget {
  const AccountUnlinkDialog({super.key, required this.unlink});

  final AccountUnlinkPort unlink;

  @override
  State<AccountUnlinkDialog> createState() => _AccountUnlinkDialogState();
}

final class _AccountUnlinkDialogState extends State<AccountUnlinkDialog> {
  bool _busy = false;
  AccountUnlinkResult? _result;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Putuskan akun dari perangkat ini?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tindakan ini mencabut sesi Sanovabase dan menghapus database '
            'Telegram lokal, encryption key, cache, serta token pada perangkat '
            'ini. Riwayat invoice dan pembayaran di backend tetap disimpan.',
          ),
          if (_result case final result?) ...[
            const SizedBox(height: 16),
            Text(
              result.isComplete
                  ? 'Akun berhasil diputuskan.'
                  : 'Penghapusan belum lengkap (${result.errorCode}). '
                        'Jangan menganggap perangkat sudah bersih.',
              key: const ValueKey('unlink-result'),
              style: TextStyle(
                color: result.isComplete
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batalkan'),
        ),
        FilledButton(
          onPressed: _busy ? null : _confirm,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(_busy ? 'Menghapus…' : 'Putuskan dan hapus data lokal'),
        ),
      ],
    );
  }

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await widget.unlink.unlink(confirmed: true);
    if (!mounted) return;
    if (result.isComplete) {
      Navigator.of(context).pop(result);
      return;
    }
    setState(() {
      _busy = false;
      _result = result;
    });
  }
}
