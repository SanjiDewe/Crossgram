import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_sticker_port.dart';
import '../../../telegram/domain/telegram_sticker_models.dart';

final class TelegramStickerPickerDialog extends StatefulWidget {
  const TelegramStickerPickerDialog({super.key, required this.port});

  final TelegramStickerPort port;

  @override
  State<TelegramStickerPickerDialog> createState() =>
      _TelegramStickerPickerDialogState();
}

final class _TelegramStickerPickerDialogState
    extends State<TelegramStickerPickerDialog> {
  final _searchController = TextEditingController();
  final _customEmojiController = TextEditingController();
  Future<List<TelegramStickerSet>>? _sets;
  Future<List<TelegramCustomEmoji>>? _customEmoji;

  @override
  void initState() {
    super.initState();
    _sets = widget.port.loadInstalledStickerSets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customEmojiController.dispose();
    super.dispose();
  }

  void _search() {
    final query = _searchController.text.trim();
    setState(() {
      _sets = query.isEmpty
          ? widget.port.loadInstalledStickerSets()
          : widget.port.searchStickerSets(query);
    });
  }

  void _loadCustomEmoji() {
    final ids = _customEmojiController.text
        .split(RegExp(r'[,\s]+'))
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    setState(() => _customEmoji = widget.port.loadCustomEmojiStickers(ids));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Stickers & custom emoji'),
    content: SizedBox(
      width: 620,
      height: 500,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    labelText: 'Search sticker sets',
                  ),
                ),
              ),
              IconButton(
                onPressed: _search,
                tooltip: 'Search',
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customEmojiController,
                  decoration: const InputDecoration(
                    labelText: 'Custom emoji ID(s)',
                  ),
                ),
              ),
              IconButton(
                onPressed: _loadCustomEmoji,
                tooltip: 'Load custom emoji',
                icon: const Icon(Icons.auto_awesome),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                if (_customEmoji != null)
                  FutureBuilder<List<TelegramCustomEmoji>>(
                    future: _customEmoji,
                    builder: (context, snapshot) => _stickerGrid(
                      context,
                      snapshot.data
                              ?.map((value) => value.sticker)
                              .toList(growable: false) ??
                          const [],
                      title: 'Custom emoji',
                    ),
                  ),
                FutureBuilder<List<TelegramStickerSet>>(
                  future: _sets,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text('Unable to load stickers: ${snapshot.error}');
                    }
                    return Column(
                      children: [
                        for (final set in snapshot.data ?? const [])
                          _stickerGrid(context, set.stickers, title: set.title),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Close'),
      ),
    ],
  );

  Widget _stickerGrid(
    BuildContext context,
    List<TelegramSticker> stickers, {
    required String title,
  }) {
    if (stickers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final sticker in stickers)
              IconButton(
                tooltip: '${sticker.emoji} · ${sticker.id}',
                onPressed: () => Navigator.of(context).pop(sticker),
                icon: Text(
                  sticker.emoji.isEmpty ? '🖼️' : sticker.emoji,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
