import 'package:material_ui/material_ui.dart';

/// Reusable Unigram-style floating chat header card.
final class TelegramChatHeaderCard extends StatelessWidget
    implements PreferredSizeWidget {
  const TelegramChatHeaderCard({
    super.key,
    required this.title,
    required this.actions,
  });

  final Widget title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: AppBar(
        toolbarHeight: 48,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: colors.shadow.withValues(alpha: .12),
        title: title,
        actions: actions,
      ),
    );
  }
}
