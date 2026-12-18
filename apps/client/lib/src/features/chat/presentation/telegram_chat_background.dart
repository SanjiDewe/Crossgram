import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../src/telegram/domain/telegram_models.dart';

enum TelegramChatBackgroundKind { solid, gradient, pattern }

/// Runtime model for the chat background. It is deliberately independent from
/// the widget so TDLib/user-selected wallpapers can replace the fallback later.
@immutable
final class TelegramChatBackgroundSpec {
  const TelegramChatBackgroundSpec({
    required this.kind,
    required this.lightColors,
    required this.darkColor,
    this.rotation = 0,
    this.imagePath,
  });

  const TelegramChatBackgroundSpec.unigramLightFallback()
    : this(
        kind: TelegramChatBackgroundKind.pattern,
        lightColors: const [Color(0xFF72BE9D), Color(0xFFF0E58A)],
        darkColor: const Color(0xFF202126),
      );

  final TelegramChatBackgroundKind kind;
  final List<Color> lightColors;
  final Color darkColor;
  final double rotation;
  final String? imagePath;

  factory TelegramChatBackgroundSpec.fromTelegram(
    TelegramThemeBackground? background,
  ) {
    if (background == null) {
      return const TelegramChatBackgroundSpec.unigramLightFallback();
    }
    final colors =
        (background.colors.isEmpty
                ? const [0xFF72BE9D, 0xFFF0E58A]
                : background.colors)
            .map((value) => Color(0xFF000000 | (value & 0x00FFFFFF)))
            .toList(growable: false);
    return TelegramChatBackgroundSpec(
      kind: switch (background.kind) {
        'gradient' || 'freeform' => TelegramChatBackgroundKind.gradient,
        _ => TelegramChatBackgroundKind.solid,
      },
      lightColors: colors,
      darkColor: colors.first,
      rotation: background.rotation.toDouble(),
      imagePath: background.localPath,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TelegramChatBackgroundSpec &&
        other.kind == kind &&
        other.darkColor == darkColor &&
        other.rotation == rotation &&
        other.imagePath == imagePath &&
        other.lightColors.length == lightColors.length &&
        other.lightColors.indexed.every(
          (entry) => entry.$2 == lightColors[entry.$1],
        );
  }

  @override
  int get hashCode =>
      Object.hashAll([kind, darkColor, rotation, imagePath, ...lightColors]);
}

final class TelegramChatBackgroundPainter extends CustomPainter {
  const TelegramChatBackgroundPainter({
    required this.spec,
    required this.isDark,
  });

  final TelegramChatBackgroundSpec spec;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint();
    if (isDark || spec.kind == TelegramChatBackgroundKind.solid) {
      background.color = isDark ? spec.darkColor : spec.lightColors.first;
    } else {
      background.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        transform: GradientRotation(spec.rotation * math.pi / 180),
        colors: spec.lightColors,
      ).createShader(Offset.zero & size);
    }
    canvas.drawRect(Offset.zero & size, background);

    if (spec.kind != TelegramChatBackgroundKind.pattern) return;
    final line = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: .055)
          : const Color(0xFF3F8C76).withValues(alpha: .20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isDark ? 1.2 : 1.35
      ..strokeCap = StrokeCap.round;
    const step = 72.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final offset = Offset(x + ((y / step).round().isEven ? 0 : 42), y);
        final kind = ((x / step).round() + (y / step).round()) % 4;
        switch (kind) {
          case 0:
            canvas.drawCircle(offset + const Offset(24, 28), 11, line);
            canvas.drawArc(
              Rect.fromCircle(
                center: offset + const Offset(24, 28),
                radius: 17,
              ),
              .4,
              4.6,
              false,
              line,
            );
          case 1:
            final path = Path()
              ..moveTo(offset.dx + 12, offset.dy + 24)
              ..quadraticBezierTo(
                offset.dx + 28,
                offset.dy + 8,
                offset.dx + 48,
                offset.dy + 24,
              )
              ..quadraticBezierTo(
                offset.dx + 28,
                offset.dy + 40,
                offset.dx + 12,
                offset.dy + 24,
              );
            canvas.drawPath(path, line);
          case 2:
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(offset.dx + 11, offset.dy + 14, 30, 24),
                const Radius.circular(5),
              ),
              line,
            );
            canvas.drawLine(
              offset + const Offset(20, 26),
              offset + const Offset(32, 26),
              line,
            );
          default:
            canvas.drawLine(
              offset + const Offset(14, 14),
              offset + const Offset(42, 42),
              line,
            );
            canvas.drawLine(
              offset + const Offset(42, 14),
              offset + const Offset(14, 42),
              line,
            );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant TelegramChatBackgroundPainter oldDelegate) =>
      oldDelegate.spec != spec || oldDelegate.isDark != isDark;
}
