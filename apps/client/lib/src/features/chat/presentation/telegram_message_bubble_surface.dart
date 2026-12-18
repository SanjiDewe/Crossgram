import 'package:material_ui/material_ui.dart';

import 'telegram_chat_visual_tokens.dart';

/// A Telegram-shaped message surface with an outgoing/incoming tail.
///
/// Unigram renders the tail through a masked composition brush. This Flutter
/// equivalent keeps the geometry in one reusable surface instead of applying
/// a generic rounded BoxDecoration at each call site.
final class TelegramMessageBubbleSurface extends StatelessWidget {
  const TelegramMessageBubbleSurface({
    super.key,
    required this.child,
    required this.isOutgoing,
    required this.isSelected,
    required this.isBareMedia,
    required this.constraints,
    required this.margin,
    required this.padding,
  });

  final Widget child;
  final bool isOutgoing;
  final bool isSelected;
  final bool isBareMedia;
  final BoxConstraints constraints;
  final EdgeInsets margin;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final tokens = TelegramChatVisualTokens.of(context);
    final content = Padding(padding: padding, child: child);
    if (isBareMedia) {
      return Container(constraints: constraints, margin: margin, child: child);
    }

    final surface = IntrinsicWidth(
      child: PhysicalShape(
        clipper: _TelegramBubbleClipper(
          outgoing: isOutgoing,
          radius: tokens.bubbleRadius,
          tailRadius: tokens.bubbleTailRadius,
        ),
        color: isSelected
            ? Theme.of(context).colorScheme.secondaryContainer
            : isOutgoing
            ? tokens.outgoingMessageBackground
            : tokens.incomingMessageBackground,
        elevation: 1.5,
        shadowColor: Colors.black.withValues(alpha: .16),
        child: content,
      ),
    );

    return Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      widthFactor: 1,
      child: Container(
        constraints: constraints,
        margin: margin,
        foregroundDecoration: isSelected
            ? ShapeDecoration(
                shape: _TelegramBubbleBorder(
                  outgoing: isOutgoing,
                  color: tokens.selectionBorder,
                  radius: tokens.bubbleRadius,
                ),
              )
            : null,
        child: surface,
      ),
    );
  }
}

final class _TelegramBubbleClipper extends CustomClipper<Path> {
  const _TelegramBubbleClipper({
    required this.outgoing,
    required this.radius,
    required this.tailRadius,
  });

  final bool outgoing;
  final double radius;
  final double tailRadius;

  @override
  Path getClip(Size size) {
    final tail = 6.0;
    final body = Rect.fromLTWH(0, 0, size.width, size.height - tail);
    final rounded = RRect.fromRectAndRadius(body, Radius.circular(radius));
    final path = Path()..addRRect(rounded);
    final tailPath = Path();
    if (outgoing) {
      tailPath
        ..moveTo(size.width - 22, size.height - tail)
        ..quadraticBezierTo(
          size.width - 5,
          size.height - tail,
          size.width,
          size.height,
        )
        ..quadraticBezierTo(
          size.width - 1,
          size.height - 1,
          size.width - tailRadius,
          size.height - 5,
        );
    } else {
      tailPath
        ..moveTo(0, size.height)
        ..quadraticBezierTo(5, size.height - tail, 22, size.height - tail)
        ..quadraticBezierTo(8, size.height - 1, tailRadius, size.height - 5);
    }
    return Path.combine(PathOperation.union, path, tailPath);
  }

  @override
  bool shouldReclip(covariant _TelegramBubbleClipper oldClipper) =>
      oldClipper.outgoing != outgoing ||
      oldClipper.radius != radius ||
      oldClipper.tailRadius != tailRadius;
}

final class _TelegramBubbleBorder extends ShapeBorder {
  const _TelegramBubbleBorder({
    required this.outgoing,
    required this.color,
    required this.radius,
  });

  final bool outgoing;
  final Color color;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(1));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  Path _path(Rect rect) {
    final bottom = rect.bottom - 6;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(rect.left, rect.top, rect.right, bottom),
          Radius.circular(radius),
        ),
      );
    if (outgoing) {
      path.lineTo(rect.right, rect.bottom);
      path.lineTo(rect.right - 22, bottom);
    } else {
      path.lineTo(rect.left, rect.bottom);
      path.lineTo(rect.left + 22, bottom);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      getOuterPath(rect, textDirection: textDirection),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  ShapeBorder scale(double t) => this;
}
