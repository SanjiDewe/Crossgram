import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations_context.dart';

final class SettingsHubScreen extends StatelessWidget {
  const SettingsHubScreen({
    super.key,
    required this.telegramSettingsBuilder,
    required this.applicationSettingsBuilder,
  });

  final WidgetBuilder telegramSettingsBuilder;
  final WidgetBuilder applicationSettingsBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            icon: Icons.send_outlined,
            title: 'Telegram',
            description: 'Telegram account and Telegram session settings',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: telegramSettingsBuilder)),
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            icon: Icons.tune_outlined,
            title: 'Crossgram / Backend',
            description: 'Application, translation, subscription and support',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: applicationSettingsBuilder),
            ),
          ),
        ],
      ),
    );
  }
}

final class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}
