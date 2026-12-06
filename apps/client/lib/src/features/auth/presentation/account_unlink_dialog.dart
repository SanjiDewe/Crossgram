import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';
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
      title: Text(appLocalizationsOf(context).disconnectDeviceTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(appLocalizationsOf(context).disconnectDeviceDescription),
          if (_result case final result?) ...[
            const SizedBox(height: 16),
            Text(
              result.isComplete
                  ? appLocalizationsOf(context).accountDisconnected
                  : appLocalizationsOf(context)
                        .disconnectIncomplete(result.errorCode ?? 'unknown'),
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
        if (_result case final result? when result.localCleanupComplete)
          FilledButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(result),
            child: Text(appLocalizationsOf(context).continueButton),
          )
        else ...[
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(appLocalizationsOf(context).cancel),
          ),
          FilledButton(
            onPressed: _busy ? null : _confirm,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              _busy
                  ? appLocalizationsOf(context).disconnecting
                  : appLocalizationsOf(context).disconnectAndDeleteLocalData,
            ),
          ),
        ],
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
