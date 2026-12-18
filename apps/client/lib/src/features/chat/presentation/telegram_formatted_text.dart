import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/application/telegram_sticker_port.dart';
import '../../../telegram/domain/telegram_sticker_models.dart';

/// Displays the plain message text with Telegram's supported formatting and
/// link entities. Unknown entities are preserved in the model but leave text
/// unchanged until Sanovabase has a renderer for them.
class TelegramFormattedText extends StatefulWidget {
  const TelegramFormattedText({
    super.key,
    required this.text,
    this.entities = const [],
    this.selectable = true,
    this.onOpenTelegramProfile,
    this.customEmojiPort,
    this.customEmojiMediaPort,
  });

  final String text;
  final List<TelegramTextEntity> entities;
  final bool selectable;
  final Future<void> Function({int? userId, String? username})?
  onOpenTelegramProfile;
  final TelegramStickerPort? customEmojiPort;
  final TelegramMediaPort? customEmojiMediaPort;

  @override
  State<TelegramFormattedText> createState() => _TelegramFormattedTextState();
}

class _TelegramFormattedTextState extends State<TelegramFormattedText> {
  final List<TapGestureRecognizer> _recognizers = [];
  final Set<String> _revealedSpoilers = {};
  Future<Map<String, TelegramSticker>>? _customEmojiFuture;
  String? _customEmojiKey;

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final baseStyle = DefaultTextStyle.of(context).style;
    final customEmojiIds = _customEmojiIds();
    _prepareCustomEmoji(customEmojiIds);
    final future = _customEmojiFuture;
    if (future == null) {
      return _richText(context, baseStyle, const {});
    }
    return FutureBuilder<Map<String, TelegramSticker>>(
      future: future,
      builder: (context, snapshot) =>
          _richText(context, baseStyle, snapshot.data ?? const {}),
    );
  }

  Widget _richText(
    BuildContext context,
    TextStyle baseStyle,
    Map<String, TelegramSticker> customEmoji,
  ) {
    final spans = _buildSpans(context, baseStyle, customEmoji);
    final text = TextSpan(style: baseStyle, children: spans);
    return widget.selectable ? SelectableText.rich(text) : Text.rich(text);
  }

  List<InlineSpan> _buildSpans(
    BuildContext context,
    TextStyle baseStyle,
    Map<String, TelegramSticker> customEmoji,
  ) {
    final text = widget.text;
    if (text.isEmpty) return const [];
    final entities = widget.entities
        .where((entity) {
          return entity.offset >= 0 &&
              entity.length > 0 &&
              entity.offset + entity.length <= text.length;
        })
        .toList(growable: false);
    if (entities.isEmpty) return [TextSpan(text: text)];

    final boundaries = <int>{0, text.length};
    for (final entity in entities) {
      boundaries
        ..add(entity.offset)
        ..add(entity.offset + entity.length);
    }
    final sorted = boundaries.toList()..sort();
    final spans = <InlineSpan>[];
    for (var index = 0; index < sorted.length - 1; index++) {
      final start = sorted[index];
      final end = sorted[index + 1];
      if (start == end) continue;
      final active = entities
          .where(
            (entity) =>
                entity.offset <= start && entity.offset + entity.length >= end,
          )
          .toList(growable: false);
      final style = _styleFor(context, baseStyle, active);
      final target = _linkTarget(text.substring(start, end), active);
      TapGestureRecognizer? recognizer;
      if (target != null) {
        recognizer = TapGestureRecognizer()
          ..onTap = () {
            final peer = _profileTarget(
              text.substring(start, end),
              active,
              target,
            );
            final callback = widget.onOpenTelegramProfile;
            if (peer != null && callback != null) {
              unawaited(callback(userId: peer.$1, username: peer.$2));
            } else {
              unawaited(_openLink(target));
            }
          };
        _recognizers.add(recognizer);
      } else if (active.any(
        (entity) => entity.kind == TelegramTextEntityKind.spoiler,
      )) {
        final spoilerKeys = active
            .where((entity) => entity.kind == TelegramTextEntityKind.spoiler)
            .map(_spoilerKey)
            .toList(growable: false);
        recognizer = TapGestureRecognizer()
          ..onTap = () => setState(() => _revealedSpoilers.addAll(spoilerKeys));
        _recognizers.add(recognizer);
      }
      final customEntity = active.cast<TelegramTextEntity?>().firstWhere(
        (entity) => entity?.kind == TelegramTextEntityKind.customEmoji,
        orElse: () => null,
      );
      final sticker = customEntity == null
          ? null
          : customEmoji[customEntity.argument ?? ''];
      if (sticker?.localPath case final path?) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _CustomEmojiAsset(
              path: path,
              fallback: text.substring(start, end),
              size: (baseStyle.fontSize ?? 14) * 1.35,
              label: text.substring(start, end),
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: text.substring(start, end),
            style: style,
            recognizer: recognizer,
          ),
        );
      }
    }
    return spans;
  }

  List<String> _customEmojiIds() => widget.entities
      .where((entity) => entity.kind == TelegramTextEntityKind.customEmoji)
      .map((entity) => entity.argument ?? '')
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList(growable: false);

  void _prepareCustomEmoji(List<String> ids) {
    final port = widget.customEmojiPort;
    final key = ids.join(',');
    if (port == null || ids.isEmpty) {
      _customEmojiKey = key;
      _customEmojiFuture = null;
      return;
    }
    if (_customEmojiKey == key) return;
    _customEmojiKey = key;
    _customEmojiFuture = _loadCustomEmoji(port, ids);
  }

  Future<Map<String, TelegramSticker>> _loadCustomEmoji(
    TelegramStickerPort port,
    List<String> ids,
  ) async {
    var stickers = await port.loadCustomEmojiStickers(ids);
    final media = widget.customEmojiMediaPort;
    final missing = stickers
        .map((emoji) => emoji.sticker)
        .where(
          (sticker) =>
              sticker.localPath == null && sticker.fileId > 0 && media != null,
        )
        .toList(growable: false);
    if (missing.isNotEmpty && media != null) {
      await Future.wait(
        missing.map((sticker) => media.downloadFile(sticker.fileId)),
      );
      stickers = await port.loadCustomEmojiStickers(ids);
    }
    return {for (final emoji in stickers) emoji.customEmojiId: emoji.sticker};
  }

  TextStyle _styleFor(
    BuildContext context,
    TextStyle baseStyle,
    List<TelegramTextEntity> entities,
  ) {
    var style = baseStyle;
    final kinds = entities.map((entity) => entity.kind).toSet();
    if (kinds.contains(TelegramTextEntityKind.bold)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    if (kinds.contains(TelegramTextEntityKind.italic)) {
      style = style.merge(const TextStyle(fontStyle: FontStyle.italic));
    }
    final decorations = <TextDecoration>[];
    if (kinds.contains(TelegramTextEntityKind.underline)) {
      decorations.add(TextDecoration.underline);
    }
    if (kinds.contains(TelegramTextEntityKind.strikethrough)) {
      decorations.add(TextDecoration.lineThrough);
    }
    if (decorations.isNotEmpty) {
      style = style.merge(
        TextStyle(decoration: TextDecoration.combine(decorations)),
      );
    }
    if (kinds.contains(TelegramTextEntityKind.code) ||
        kinds.contains(TelegramTextEntityKind.pre)) {
      style = style.merge(
        TextStyle(
          fontFamily: 'monospace',
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
        ),
      );
    }
    if (kinds.contains(TelegramTextEntityKind.customEmoji)) {
      // The custom emoji document is resolved through TelegramStickerPort in
      // the picker. Until a document is downloaded for an inline entity,
      // preserve the original Unicode fallback and make the entity explicit
      // instead of silently treating it as ordinary text.
      style = style.merge(
        TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: (baseStyle.fontSize ?? 14) * 1.15,
        ),
      );
    }
    final hiddenSpoiler = entities.any(
      (entity) =>
          entity.kind == TelegramTextEntityKind.spoiler &&
          !_revealedSpoilers.contains(_spoilerKey(entity)),
    );
    if (kinds.contains(TelegramTextEntityKind.spoiler)) {
      final spoilerColor = Theme.of(context).colorScheme.secondaryContainer;
      style = style.merge(
        TextStyle(
          backgroundColor: spoilerColor,
          color: hiddenSpoiler ? spoilerColor : null,
        ),
      );
    }
    if (kinds.any(_isLinkKind)) {
      style = style.merge(
        TextStyle(
          color: Theme.of(context).colorScheme.primary,
          decoration: TextDecoration.underline,
        ),
      );
    }
    return style;
  }

  String _spoilerKey(TelegramTextEntity entity) =>
      '${entity.offset}:${entity.length}';

  String? _linkTarget(String visibleText, List<TelegramTextEntity> active) {
    for (final entity in active.reversed) {
      switch (entity.kind) {
        case TelegramTextEntityKind.textUrl:
          return entity.argument;
        case TelegramTextEntityKind.url:
          return visibleText;
        case TelegramTextEntityKind.email:
          return 'mailto:$visibleText';
        case TelegramTextEntityKind.phoneNumber:
          return 'tel:$visibleText';
        case TelegramTextEntityKind.mention:
          final username = visibleText.startsWith('@')
              ? visibleText.substring(1)
              : visibleText;
          if (RegExp(r'^[A-Za-z0-9_]{5,32}$').hasMatch(username)) {
            return 'https://t.me/$username';
          }
          break;
        case TelegramTextEntityKind.mentionName:
          final userId = int.tryParse(entity.argument ?? '');
          if (userId != null && userId > 0) return 'tg://user?id=$userId';
          break;
        default:
          break;
      }
    }
    return null;
  }

  (int?, String?)? _profileTarget(
    String visibleText,
    List<TelegramTextEntity> active,
    String target,
  ) {
    for (final entity in active.reversed) {
      if (entity.kind == TelegramTextEntityKind.mention) {
        final username = visibleText.startsWith('@')
            ? visibleText.substring(1)
            : visibleText;
        if (RegExp(r'^[A-Za-z0-9_]{5,32}$').hasMatch(username)) {
          return (null, username);
        }
      }
      if (entity.kind == TelegramTextEntityKind.mentionName) {
        final userId = int.tryParse(entity.argument ?? '');
        if (userId != null && userId > 0) return (userId, null);
      }
    }
    final uri = Uri.tryParse(target);
    if (uri == null ||
        !const {
          't.me',
          'www.t.me',
          'telegram.me',
          'www.telegram.me',
        }.contains(uri.host.toLowerCase())) {
      return null;
    }
    final segments = uri.pathSegments;
    if (segments.length != 1 ||
        !RegExp(r'^[A-Za-z0-9_]{5,32}$').hasMatch(segments.single)) {
      return null;
    }
    return (null, segments.single);
  }

  bool _isLinkKind(TelegramTextEntityKind kind) => switch (kind) {
    TelegramTextEntityKind.url ||
    TelegramTextEntityKind.textUrl ||
    TelegramTextEntityKind.email ||
    TelegramTextEntityKind.phoneNumber => true,
    TelegramTextEntityKind.mention ||
    TelegramTextEntityKind.mentionName => true,
    _ => false,
  };

  Future<void> _openLink(String target) async {
    final parsed = Uri.tryParse(target);
    if (parsed == null) return;
    final uri = parsed.hasScheme ? parsed : Uri.tryParse('https://$target');
    if (uri == null ||
        !const {'http', 'https', 'mailto', 'tel', 'tg'}.contains(uri.scheme)) {
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }
}

final class _CustomEmojiAsset extends StatelessWidget {
  const _CustomEmojiAsset({
    required this.path,
    required this.fallback,
    required this.size,
    required this.label,
  });

  final String path;
  final String fallback;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: Image.file(
      File(path),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => Text(
        fallback,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: size * .85,
        ),
      ),
    ),
  );
}
