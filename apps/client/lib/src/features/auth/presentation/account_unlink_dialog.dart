import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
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
                  : _failureMessage(result, appLocalizationsOf(context)),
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
        if (_result case final result?
            when result.telegramDeletion?.isComplete == true)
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
                  : _result == null
                  ? appLocalizationsOf(context).disconnectAndDeleteLocalData
                  : appLocalizationsOf(context).retry,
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

  String _failureMessage(AccountUnlinkResult result, AppLocalizations l10n) {
    if (!result.backendRevoked) {
      return l10n.disconnectIncomplete(l10n.disconnectBackendFailed);
    }
    if (!(result.telegramDeletion?.isComplete ?? false)) {
      return l10n.disconnectIncomplete(l10n.disconnectTelegramCleanupFailed);
    }
    if (!(result.secretDeletion?.isComplete ?? false)) {
      return l10n.disconnectIncomplete(l10n.disconnectSecretCleanupFailed);
    }
    return l10n.disconnectIncomplete(l10n.disconnectGenericFailed);
  }
}
