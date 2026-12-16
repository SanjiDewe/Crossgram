import 'package:material_ui/material_ui.dart';

import '../../../../src/telegram/domain/telegram_models.dart';

final class TelegramSettingsScreen extends StatelessWidget {
  const TelegramSettingsScreen({
    super.key,
    required this.account,
    required this.connectionState,
  });

  final TelegramAccount? account;
  final TelegramConnectionState connectionState;

  @override
  Widget build(BuildContext context) {
    final currentAccount = account;
    return Scaffold(
      appBar: AppBar(title: const Text('Telegram')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(currentAccount?.displayName ?? 'Telegram account'),
              subtitle: Text(
                currentAccount == null
                    ? 'Not connected'
                    : 'Telegram user ID: ${currentAccount.userId}',
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Telegram session',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Connection status'),
            subtitle: Text(_connectionLabel(connectionState)),
          ),
          const Divider(),
          const Text(
            'These settings belong to Telegram and TDLib. Crossgram and backend settings are kept in the separate section.',
          ),
          const SizedBox(height: 16),
          const Text(
            'Chat, account, notification and privacy behavior remains Telegram-owned and is never stored as Crossgram backend configuration.',
          ),
        ],
      ),
    );
  }

  static String _connectionLabel(TelegramConnectionState state) =>
      switch (state) {
        TelegramConnectionState.connecting => 'Connecting',
        TelegramConnectionState.ready => 'Connected',
        TelegramConnectionState.offline => 'Offline',
        TelegramConnectionState.closed => 'Disconnected',
      };
}
