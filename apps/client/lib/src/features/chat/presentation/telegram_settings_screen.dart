import 'package:material_ui/material_ui.dart';

import '../../../../src/l10n/app_localizations_context.dart';
import '../../../../src/l10n/generated/app_localizations.dart';
import '../../../../src/telegram/application/telegram_session_port.dart';
import '../../../../src/telegram/application/telegram_account_profile_port.dart';
import '../../../../src/telegram/domain/telegram_models.dart';

final class TelegramSettingsScreen extends StatefulWidget {
  const TelegramSettingsScreen({
    super.key,
    required this.account,
    required this.connectionState,
    this.sessionPort,
    this.accountProfilePort,
  });

  final TelegramAccount? account;
  final TelegramConnectionState connectionState;
  final TelegramSessionPort? sessionPort;
  final TelegramAccountProfilePort? accountProfilePort;

  @override
  State<TelegramSettingsScreen> createState() => _TelegramSettingsScreenState();
}

final class _TelegramSettingsScreenState extends State<TelegramSettingsScreen> {
  late Future<List<TelegramActiveSession>>? _sessions = _loadSessions();

  Future<List<TelegramActiveSession>>? _loadSessions() {
    return widget.sessionPort?.loadActiveSessions();
  }

  void _refreshSessions() => setState(() {
    _sessions = _loadSessions();
  });

  Future<void> _terminate(TelegramActiveSession session) async {
    final port = widget.sessionPort;
    if (port == null || session.isCurrent) return;
    final l10n = appLocalizationsOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.terminateSessionTitle),
        content: Text(l10n.terminateSessionBody(session.applicationName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.terminateSession),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await port.terminateSession(sessionId: session.id);
      if (mounted) _refreshSessions();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.sessionActionFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentAccount = widget.account;
    final l10n = appLocalizationsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.telegramSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(
                    currentAccount?.displayName ?? l10n.telegramAccount,
                  ),
                  subtitle: Text(
                    currentAccount == null
                        ? l10n.telegramNotConnected
                        : '${l10n.telegramUserId}: ${currentAccount.userId}',
                  ),
                ),
                if (currentAccount != null && widget.accountProfilePort != null)
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(l10n.editProfile),
                    onTap: _editProfile,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.telegramSession,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          _SettingsSection(
            child: ListTile(
              leading: const Icon(Icons.sync),
              title: Text(l10n.connectionStatus),
              subtitle: Text(_connectionLabel(widget.connectionState, l10n)),
            ),
          ),
          if (widget.sessionPort != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.telegramDevices,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: _refreshSessions,
                  tooltip: l10n.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            FutureBuilder<List<TelegramActiveSession>>(
              future: _sessions,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return _SettingsSection(
                    child: ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: Text(l10n.sessionLoadFailed),
                      trailing: TextButton(
                        onPressed: _refreshSessions,
                        child: Text(l10n.retry),
                      ),
                    ),
                  );
                }
                final sessions = snapshot.data ?? const [];
                if (sessions.isEmpty) {
                  return _SettingsSection(
                    child: ListTile(
                      leading: const Icon(Icons.devices_outlined),
                      title: Text(l10n.noActiveSessions),
                    ),
                  );
                }
                return _SettingsSection(
                  child: Column(
                    children: [
                      for (var index = 0; index < sessions.length; index++) ...[
                        if (index > 0) const Divider(height: 1, indent: 56),
                        _sessionTile(sessions[index], l10n),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 16),
          Text(l10n.telegramSettingsOwnership),
        ],
      ),
    );
  }

  Future<void> _editProfile() async {
    final port = widget.accountProfilePort;
    final account = widget.account;
    if (port == null || account == null) return;
    final names = account.displayName.trim().split(RegExp(r'\s+'));
    final firstNameController = TextEditingController(
      text: names.isEmpty ? '' : names.first,
    );
    final lastNameController = TextEditingController(
      text: names.length < 2 ? '' : names.skip(1).join(' '),
    );
    final bioController = TextEditingController();
    try {
      final submitted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(appLocalizationsOf(dialogContext).editProfile),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: firstNameController,
                  decoration: InputDecoration(
                    labelText: appLocalizationsOf(dialogContext).firstNameLabel,
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: lastNameController,
                  decoration: InputDecoration(
                    labelText: appLocalizationsOf(dialogContext).lastNameLabel,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bioController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: appLocalizationsOf(dialogContext).bioLabel,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(appLocalizationsOf(dialogContext).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(appLocalizationsOf(dialogContext).saveSettings),
            ),
          ],
        ),
      );
      if (submitted != true || !mounted) return;
      try {
        await port.updateMyProfile(
          firstName: firstNameController.text,
          lastName: lastNameController.text,
          bio: bioController.text,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(appLocalizationsOf(context).profileUpdated)),
          );
        }
      } on Object {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(appLocalizationsOf(context).profileUpdateFailed),
            ),
          );
        }
      }
    } finally {
      firstNameController.dispose();
      lastNameController.dispose();
      bioController.dispose();
    }
  }

  Widget _sessionTile(TelegramActiveSession session, AppLocalizations l10n) {
    final title = session.applicationName.isEmpty
        ? session.deviceModel
        : session.applicationName;
    final device = [
      session.deviceModel,
      session.applicationVersion,
    ].where((part) => part.isNotEmpty).join(' · ');
    final details = [
      session.platform,
      session.systemVersion,
      ?session.ipAddress,
      ?session.country,
    ].where((part) => part.isNotEmpty).join(' · ');
    final subtitle = [
      device,
      details,
    ].where((part) => part.isNotEmpty).join('\n');
    return ListTile(
      leading: Icon(
        session.isCurrent ? Icons.computer_outlined : Icons.devices_outlined,
      ),
      title: Text(
        session.isCurrent ? '$title · ${l10n.currentSession}' : title,
      ),
      subtitle: Text(subtitle.isEmpty ? l10n.sessionUnknownDevice : subtitle),
      trailing: session.isCurrent
          ? null
          : IconButton(
              tooltip: l10n.terminateSession,
              onPressed: () => _terminate(session),
              icon: const Icon(Icons.logout),
            ),
    );
  }

  static String _connectionLabel(
    TelegramConnectionState state,
    AppLocalizations l10n,
  ) => switch (state) {
    TelegramConnectionState.connecting => l10n.connecting,
    TelegramConnectionState.ready => l10n.connected,
    TelegramConnectionState.offline => l10n.offline,
    TelegramConnectionState.closed => l10n.disconnected,
  };
}

final class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}
