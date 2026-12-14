import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../telegram/application/telegram_chat_media_search_port.dart';
import '../../../telegram/application/telegram_peer_profile_port.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../application/chat_message_reducer.dart';
import 'telegram_formatted_text.dart';

final class TelegramPeerProfileScreen extends StatefulWidget {
  const TelegramPeerProfileScreen({
    super.key,
    required this.port,
    this.mediaPort,
    this.chatId,
    this.userId,
    this.username,
    this.mediaMessages = const [],
    this.mediaNextFromMessageId,
  });

  final TelegramPeerProfilePort port;
  final TelegramChatMediaSearchPort? mediaPort;
  final int? chatId;
  final int? userId;
  final String? username;
  final List<LocalMessageState> mediaMessages;
  final int? mediaNextFromMessageId;

  @override
  State<TelegramPeerProfileScreen> createState() =>
      _TelegramPeerProfileScreenState();
}

final class _TelegramPeerProfileScreenState
    extends State<TelegramPeerProfileScreen> {
  late Future<TelegramPeerProfile> _profile = _load();
  late final List<LocalMessageState> _profileMessages;
  bool _mediaLoading = false;
  TelegramChatMediaFilter _mediaFilter = TelegramChatMediaFilter.all;
  late final Map<TelegramChatMediaFilter, int?> _mediaCursors = {
    for (final filter in TelegramChatMediaFilter.values)
      filter: widget.mediaNextFromMessageId,
  };

  @override
  void initState() {
    super.initState();
    _profileMessages = widget.mediaMessages.toList(growable: true);
  }

  @override
  void didUpdateWidget(covariant TelegramPeerProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.mediaMessages, widget.mediaMessages) ||
        oldWidget.mediaNextFromMessageId != widget.mediaNextFromMessageId) {
      _profileMessages
        ..clear()
        ..addAll(widget.mediaMessages);
      for (final filter in TelegramChatMediaFilter.values) {
        _mediaCursors[filter] = widget.mediaNextFromMessageId;
      }
    }
  }

  Future<TelegramPeerProfile> _load() => widget.port.getPeerProfile(
    chatId: widget.chatId,
    userId: widget.userId,
    username: widget.username,
  );

  void _retry() => setState(() => _profile = _load());

  Future<void> _loadMoreMedia() async {
    final port = widget.mediaPort;
    final chatId = widget.chatId;
    final fromMessageId = _mediaCursors[_mediaFilter];
    if (_mediaLoading ||
        port == null ||
        chatId == null ||
        fromMessageId == null) {
      return;
    }
    setState(() => _mediaLoading = true);
    try {
      final page = await port.searchChatMediaPage(
        chatId,
        limit: 50,
        fromMessageId: fromMessageId,
        filter: _mediaFilter,
      );
      if (!mounted) return;
      final existing = _profileMessages
          .map((message) => message.identity)
          .toSet();
      setState(() {
        _profileMessages.addAll(
          page.messages
              .where((message) => message.media != null)
              .where(
                (message) => existing.add(
                  MessageIdentity(
                    chatId: message.chatId,
                    messageId: message.messageId,
                  ),
                ),
              )
              .map(_toLocalMessage)
              .toList(),
        );
        _mediaCursors[_mediaFilter] = page.nextFromMessageId;
        _mediaLoading = false;
      });
    } on Object {
      if (mounted) setState(() => _mediaLoading = false);
    }
  }

  void _syncWidgetMessages() {
    final incoming = widget.mediaMessages;
    if (incoming.isEmpty && _profileMessages.isNotEmpty) return;
    if (incoming.length == _profileMessages.length &&
        incoming.asMap().entries.every(
          (entry) =>
              entry.value.identity == _profileMessages[entry.key].identity,
        )) {
      return;
    }
    _profileMessages
      ..clear()
      ..addAll(incoming);
  }

  static LocalMessageState _toLocalMessage(TelegramMessageUpdate update) =>
      LocalMessageState(
        identity: MessageIdentity(
          chatId: update.chatId,
          messageId: update.messageId,
        ),
        originalText: update.text,
        isOutgoing: update.isOutgoing,
        delivery: update.delivery,
        media: update.media,
        entities: update.entities,
        unsupportedContentType: update.unsupportedContentType,
        sender: update.sender,
        dateUnixSeconds: update.dateUnixSeconds,
        status: update.status,
        mediaAlbumId: update.mediaAlbumId,
        canRetry: update.canRetry,
        reactions: update.reactions,
        serviceMessage: update.serviceMessage,
      );

  @override
  Widget build(BuildContext context) {
    _syncWidgetMessages();
    final l10n = appLocalizationsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: FutureBuilder<TelegramPeerProfile>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.profileLoadFailed),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retry,
                    child: Text(appLocalizationsOf(context).retry),
                  ),
                ],
              ),
            );
          }
          final profile = snapshot.data;
          if (profile == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final avatarPath = profile.avatarLocalPath;
          final mediaMessages = _profileMessages
              .where((message) => message.media != null)
              .toList(growable: false);
          final visualMediaMessages = mediaMessages
              .where(
                (message) => switch (message.media!.kind) {
                  TelegramMediaKind.photo ||
                  TelegramMediaKind.video ||
                  TelegramMediaKind.animation ||
                  TelegramMediaKind.sticker => true,
                  TelegramMediaKind.document ||
                  TelegramMediaKind.audio ||
                  TelegramMediaKind.voiceNote => false,
                },
              )
              .toList(growable: false);
          final fileMessages = mediaMessages
              .where(
                (message) => message.media!.kind == TelegramMediaKind.document,
              )
              .toList(growable: false);
          final linkMessages = _profileMessages
              .where(
                (message) => message.entities.any(
                  (entity) => switch (entity.kind) {
                    TelegramTextEntityKind.url ||
                    TelegramTextEntityKind.textUrl ||
                    TelegramTextEntityKind.email ||
                    TelegramTextEntityKind.phoneNumber => true,
                    _ => false,
                  },
                ),
              )
              .toList(growable: false);
          final details = ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 54,
                      backgroundImage: avatarPath == null || avatarPath.isEmpty
                          ? null
                          : FileImage(File(avatarPath)),
                      onBackgroundImageError:
                          avatarPath == null || avatarPath.isEmpty
                          ? null
                          : (_, _) {},
                      child: avatarPath == null || avatarPath.isEmpty
                          ? Text(_initials(profile.title))
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      profile.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (profile.kind != TelegramPeerProfileKind.user)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(_kindLabel(profile.kind, l10n)),
                      ),
                    if (profile.memberCount case final count?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(l10n.groupMemberCount(count)),
                      ),
                    if (profile.presence case final presence?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _presenceLabel(context, presence, l10n),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
              if (profile.username != null ||
                  profile.phoneNumber != null ||
                  profile.description != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: .42),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        if (profile.username case final username?)
                          ListTile(
                            leading: const Icon(Icons.alternate_email),
                            title: Text(username),
                            subtitle: Text(l10n.usernameLabel),
                          ),
                        if (profile.phoneNumber case final phone?) ...[
                          if (profile.username != null)
                            const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.phone_outlined),
                            title: Text(phone),
                            subtitle: Text(l10n.phoneNumber),
                          ),
                        ],
                        if (profile.description case final description?) ...[
                          if (profile.username != null ||
                              profile.phoneNumber != null)
                            const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.info_outline),
                            title: Text(description),
                            subtitle: Text(
                              profile.kind == TelegramPeerProfileKind.user
                                  ? l10n.bioLabel
                                  : l10n.descriptionLabel,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
          final tabs = <Tab>[Tab(text: l10n.profileTitle)];
          final pages = <Widget>[details];
          final tabFilters = <TelegramChatMediaFilter?>[null];
          if (visualMediaMessages.isNotEmpty) {
            tabs.add(Tab(text: l10n.profileMedia));
            pages.add(_mediaGallery(visualMediaMessages, l10n));
            tabFilters.add(TelegramChatMediaFilter.photoAndVideo);
          }
          if (fileMessages.isNotEmpty) {
            tabs.add(Tab(text: l10n.searchFilterFiles));
            pages.add(_mediaGallery(fileMessages, l10n));
            tabFilters.add(TelegramChatMediaFilter.files);
          }
          if (linkMessages.isNotEmpty) {
            tabs.add(Tab(text: l10n.searchFilterLinks));
            pages.add(_linksList(linkMessages));
            tabFilters.add(TelegramChatMediaFilter.links);
          }
          if (tabs.length == 1) return details;
          return DefaultTabController(
            length: tabs.length,
            child: Column(
              children: [
                TabBar(
                  tabs: tabs,
                  onTap: (index) {
                    final filter = tabFilters[index];
                    if (filter != null && filter != _mediaFilter) {
                      setState(() => _mediaFilter = filter);
                    }
                  },
                ),
                Expanded(child: TabBarView(children: pages)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _mediaPreview(TelegramMediaAttachment media) {
    final path = media.localPath;
    final child = path == null || path.isEmpty
        ? Icon(_mediaIcon(media.kind), size: 28)
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(_mediaIcon(media.kind), size: 28),
          );
    return SizedBox(
      width: 86,
      height: 86,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _mediaGallery(
    List<LocalMessageState> messages,
    AppLocalizations l10n,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: messages.length,
          itemBuilder: (context, index) =>
              _mediaPreview(messages[index].media!),
        ),
        if (_mediaCursors[_mediaFilter] != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: OutlinedButton.icon(
              onPressed: _mediaLoading ? null : _loadMoreMedia,
              icon: _mediaLoading
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more),
              label: Text(l10n.loadMoreChats),
            ),
          ),
      ],
    );
  }

  Widget _linksList(List<LocalMessageState> messages) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final message = messages[index];
        return ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          leading: const Icon(Icons.link),
          title: TelegramFormattedText(
            text: message.originalText,
            entities: message.entities,
            selectable: false,
          ),
        );
      },
    );
  }

  static IconData _mediaIcon(TelegramMediaKind kind) => switch (kind) {
    TelegramMediaKind.photo => Icons.image_outlined,
    TelegramMediaKind.video => Icons.movie_outlined,
    TelegramMediaKind.document => Icons.insert_drive_file_outlined,
    TelegramMediaKind.audio => Icons.audiotrack_outlined,
    TelegramMediaKind.voiceNote => Icons.mic_none_outlined,
    TelegramMediaKind.animation => Icons.gif_box_outlined,
    TelegramMediaKind.sticker => Icons.sticky_note_2_outlined,
  };

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    return words
        .take(2)
        .where((word) => word.isNotEmpty)
        .map((word) => word.substring(0, 1))
        .join();
  }

  static String _kindLabel(
    TelegramPeerProfileKind kind,
    AppLocalizations l10n,
  ) => switch (kind) {
    TelegramPeerProfileKind.user => l10n.privateChatType,
    TelegramPeerProfileKind.basicGroup => l10n.basicGroupType,
    TelegramPeerProfileKind.supergroup => l10n.supergroupType,
    TelegramPeerProfileKind.channel => l10n.channelType,
  };

  static String _presenceLabel(
    BuildContext context,
    TelegramUserPresence presence,
    AppLocalizations l10n,
  ) => switch (presence.kind) {
    TelegramUserPresenceKind.online => l10n.presenceOnline,
    TelegramUserPresenceKind.offline => _offlinePresenceLabel(
      context,
      presence.lastSeenUnixSeconds,
      l10n,
    ),
    TelegramUserPresenceKind.recently => l10n.presenceRecently,
    TelegramUserPresenceKind.lastWeek => l10n.presenceLastWeek,
    TelegramUserPresenceKind.lastMonth => l10n.presenceLastMonth,
    TelegramUserPresenceKind.empty => '',
  };

  static String _offlinePresenceLabel(
    BuildContext context,
    int? unixSeconds,
    AppLocalizations l10n,
  ) {
    if (unixSeconds == null || unixSeconds <= 0) return l10n.presenceOffline;
    final lastSeen = DateTime.fromMillisecondsSinceEpoch(
      unixSeconds * 1000,
      isUtc: true,
    ).toLocal();
    final now = DateTime.now();
    if (lastSeen.year == now.year &&
        lastSeen.month == now.month &&
        lastSeen.day == now.day) {
      final time = MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(lastSeen));
      return l10n.presenceLastSeenAt(time);
    }
    return l10n.presenceLastSeenAt(
      MaterialLocalizations.of(context).formatMediumDate(lastSeen),
    );
  }
}
