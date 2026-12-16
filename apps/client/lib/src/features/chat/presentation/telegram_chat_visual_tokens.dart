import 'package:material_ui/material_ui.dart';

/// Shared visual tokens for the Telegram conversation surface.
///
/// These tokens intentionally mirror the responsibilities of Unigram's theme
/// resources. Widgets should consume this object instead of choosing message
/// colors and geometry independently.
@immutable
final class TelegramChatVisualTokens {
  const TelegramChatVisualTokens._({required this.isDark});

  factory TelegramChatVisualTokens.of(BuildContext context) {
    return TelegramChatVisualTokens._(
      isDark: Theme.of(context).brightness == Brightness.dark,
    );
  }

  final bool isDark;

  Color get incomingMessageBackground =>
      isDark ? const Color(0xFF2B2D33) : Colors.white;

  Color get outgoingMessageBackground =>
      isDark ? const Color(0xFF315C5A) : const Color(0xFFE1FFC7);

  Color get messageForeground =>
      isDark ? const Color(0xFFF2F3F5) : const Color(0xFF1E2925);

  Color get messageSubtleForeground =>
      isDark ? const Color(0xFFB6BAC2) : const Color(0xFF71817A);

  Color get selectionBorder =>
      isDark ? const Color(0xFF74B8FF) : const Color(0xFF2388D9);

  Color get composerBackground =>
      isDark ? const Color(0xFF282A30) : const Color(0xFFFFFEF7);

  Color get composerBorder =>
      isDark ? Colors.transparent : const Color(0x18000000);

  double get messageMaxWidth => 480;
  double get mediaMaxWidth => 380;
  double get bubbleRadius => 13;
  double get bubbleTailRadius => 4;
  double get toolbarRadius => 24;
}
