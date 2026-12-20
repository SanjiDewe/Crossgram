import 'package:material_ui/material_ui.dart';

/// Shared visual tokens for the Telegram conversation surface.
///
/// These tokens intentionally mirror the responsibilities of Unigram's theme
/// resources. Widgets should consume this object instead of choosing message
/// colors and geometry independently.
@immutable
final class TelegramChatVisualTokens {
  const TelegramChatVisualTokens._({
    required this.isDark,
    required this.colors,
  });

  factory TelegramChatVisualTokens.of(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TelegramChatVisualTokens._(
      isDark: Theme.of(context).brightness == Brightness.dark,
      colors: colors,
    );
  }

  final bool isDark;
  final ColorScheme colors;

  Color get incomingMessageBackground =>
      isDark ? colors.surfaceContainerHighest : colors.surface;

  Color get outgoingMessageBackground => colors.primaryContainer;

  Color get messageForeground => colors.onSurface;

  Color get messageSubtleForeground => colors.onSurfaceVariant;

  Color get selectionBorder => colors.primary;

  Color get composerBackground => colors.surface;

  Color get composerBorder => isDark
      ? Colors.transparent
      : colors.outlineVariant.withValues(alpha: .45);

  double get messageMaxWidth => 480;
  double get mediaMaxWidth => 380;
  double get bubbleRadius => 13;
  double get bubbleTailRadius => 4;
  double get toolbarRadius => 24;
}
