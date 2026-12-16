import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../telegram/application/telegram_chat_media_search_port.dart';
import '../../../telegram/application/telegram_peer_profile_port.dart';
import '../../../telegram/application/telegram_chat_member_port.dart';
import '../../../telegram/application/telegram_chat_invite_port.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../application/chat_message_reducer.dart';
import '../domain/chat_id.dart';
import 'telegram_formatted_text.dart';
import 'telegram_chat_invite_links_screen.dart';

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
    this.memberPort,
    this.invitePort,
  });

  final TelegramPeerProfilePort port;
  final TelegramChatMediaSearchPort? mediaPort;
  final int? chatId;
  final int? userId;
  final String? username;
  final List<LocalMessageState> mediaMessages;
  final int? mediaNextFromMessageId;
  final TelegramChatMemberPort? memberPort;
  final TelegramChatInvitePort? invitePort;

  @override
  State<TelegramPeerProfileScreen> createState() =>
      _TelegramPeerProfileScreenState();
}

enum _MemberAction { ban, unban, restrict, unrestrict, promote, demote }

final class _TelegramPeerProfileScreenState
    extends State<TelegramPeerProfileScreen> {
  late Future<TelegramPeerProfile> _profile = _load();
  late final List<LocalMessageState> _profileMessages;
  late Future<List<TelegramChatMemberSummary>> _membersFuture;
  late Future<(bool canRestrict, bool canPromote)> _memberCapabilitiesFuture;
  int? _memberActionInProgress;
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
    _membersFuture = _loadMembers();
    _memberCapabilitiesFuture = _loadMemberCapabilities();
  }

  Future<List<TelegramChatMemberSummary>> _loadMembers() async {
    final port = widget.memberPort;
    final chatId = widget.chatId;
    if (port == null || chatId == null) return const [];
    try {
      return await port.loadChatMembers(chatId: ChatId(chatId));
    } on Object {
      // A profile can be opened for a peer whose chat type has no member
      // listing. Keep that optional tab empty instead of leaking a protocol
      // exception into the UI isolate.
      return const [];
    }
  }

  Future<(bool canRestrict, bool canPromote)> _loadMemberCapabilities() async {
    final port = widget.memberPort;
    final chatId = widget.chatId;
    if (port == null || chatId == null) return (false, false);
    final id = ChatId(chatId);
    try {
      final canRestrict = await port.canManageChatMembers(chatId: id);
      final canPromote = await port.canPromoteChatMembers(chatId: id);
      return (canRestrict, canPromote);
    } on Object {
      return (false, false);
    }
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

  void _retry() => setState(() {
    _profile = _load();
  });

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
                  TelegramMediaKind.voiceNote ||
                  TelegramMediaKind.contact ||
                  TelegramMediaKind.location => false,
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
                        if (profile.kind != TelegramPeerProfileKind.user &&
                            widget.invitePort != null &&
                            widget.chatId != null)
                          ListTile(
                            leading: const Icon(Icons.link_outlined),
                            title: Text(l10n.inviteLinks),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TelegramChatInviteLinksScreen(
                                  port: widget.invitePort!,
                                  chatId: ChatId(widget.chatId!),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
          final tabs = <Tab>[Tab(text: l10n.profileTitle)];
          final pages = <Widget>[details];
          final tabFilters = <TelegramChatMediaFilter?>[null];
          final hasMediaSections =
              mediaMessages.isNotEmpty ||
              (widget.chatId != null && widget.mediaPort != null);
          if (hasMediaSections) {
            tabs.add(Tab(text: l10n.profileMedia));
            pages.add(_mediaGallery(visualMediaMessages, l10n));
            tabFilters.add(TelegramChatMediaFilter.photoAndVideo);
            tabs.add(Tab(text: l10n.searchFilterFiles));
            pages.add(_mediaGallery(fileMessages, l10n));
            tabFilters.add(TelegramChatMediaFilter.files);
            tabs.add(Tab(text: l10n.searchFilterLinks));
            pages.add(_linksList(linkMessages));
            tabFilters.add(TelegramChatMediaFilter.links);
          }
          if (profile.kind != TelegramPeerProfileKind.user &&
              widget.memberPort != null) {
            tabs.add(Tab(text: l10n.members));
            pages.add(_membersView(l10n));
            tabFilters.add(null);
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

  Widget _membersView(AppLocalizations l10n) {
    return FutureBuilder<(bool canRestrict, bool canPromote)>(
      future: _memberCapabilitiesFuture,
      builder: (context, capabilitiesSnapshot) {
        final canManage = capabilitiesSnapshot.data?.$1 == true;
        final canPromote = capabilitiesSnapshot.data?.$2 == true;
        return FutureBuilder<List<TelegramChatMemberSummary>>(
          future: _membersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text(l10n.membersLoadFailed));
            }
            final members = snapshot.data ?? const [];
            if (members.isEmpty) {
              return Center(child: Text(l10n.noMembers));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: members.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 56),
              itemBuilder: (context, index) {
                final member = members[index];
                final subtitle = [
                  if (member.username case final username?) '@$username',
                  member.role.name,
                ].join(' · ');
                final actions = switch (member.role) {
                  TelegramChatMemberRole.banned => const [_MemberAction.unban],
                  TelegramChatMemberRole.restricted => const [
                    _MemberAction.unrestrict,
                  ],
                  TelegramChatMemberRole.administrator =>
                    canPromote
                        ? const [_MemberAction.demote]
                        : const <_MemberAction>[],
                  TelegramChatMemberRole.owner => const <_MemberAction>[],
                  _ => [
                    if (canManage) ...[
                      _MemberAction.ban,
                      _MemberAction.restrict,
                    ],
                    if (canPromote) _MemberAction.promote,
                  ],
                };
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(_initials(member.displayName)),
                  ),
                  title: Text(
                    member.displayName.isEmpty
                        ? l10n.telegramAccount
                        : member.displayName,
                  ),
                  subtitle: Text(subtitle),
                  trailing:
                      (canManage || canPromote) &&
                          actions.isNotEmpty &&
                          _memberActionInProgress != member.userId
                      ? PopupMenuButton<_MemberAction>(
                          onSelected: (value) =>
                              unawaited(_moderateMember(member, value)),
                          itemBuilder: (context) => [
                            for (final action in actions)
                              PopupMenuItem(
                                value: action,
                                child: Text(_memberActionLabel(action, l10n)),
                              ),
                          ],
                        )
                      : _memberActionInProgress == member.userId
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _moderateMember(
    TelegramChatMemberSummary member,
    _MemberAction action,
  ) async {
    final port = widget.memberPort;
    final chatId = widget.chatId;
    if (port == null || chatId == null) return;
    final l10n = appLocalizationsOf(context);
    final selectedRights = action == _MemberAction.promote
        ? await _chooseAdminRights(l10n)
        : null;
    if (!mounted) return;
    if (action == _MemberAction.promote && selectedRights == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_memberActionTitle(action, l10n)),
        content: Text(_memberActionExplanation(action, l10n)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(_memberActionLabel(action, l10n)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _memberActionInProgress = member.userId);
    try {
      if (action == _MemberAction.ban) {
        await port.banChatMember(chatId: ChatId(chatId), userId: member.userId);
      } else if (action == _MemberAction.unban) {
        await port.unbanChatMember(
          chatId: ChatId(chatId),
          userId: member.userId,
        );
      } else if (action == _MemberAction.restrict) {
        await port.restrictChatMember(
          chatId: ChatId(chatId),
          userId: member.userId,
        );
      } else if (action == _MemberAction.unrestrict) {
        await port.unrestrictChatMember(
          chatId: ChatId(chatId),
          userId: member.userId,
        );
      } else if (action == _MemberAction.promote) {
        await port.promoteChatMember(
          chatId: ChatId(chatId),
          userId: member.userId,
          rights: selectedRights!,
        );
      } else {
        await port.demoteChatMember(
          chatId: ChatId(chatId),
          userId: member.userId,
        );
      }
      if (mounted) {
        setState(() {
          _membersFuture = _loadMembers();
        });
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.memberActionFailed)));
      }
    } finally {
      if (mounted) setState(() => _memberActionInProgress = null);
    }
  }

  Future<TelegramChatMemberAdminRights?> _chooseAdminRights(
    AppLocalizations l10n,
  ) async {
    var rights = const TelegramChatMemberAdminRights();
    return showDialog<TelegramChatMemberAdminRights>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          SwitchListTile rightTile(
            String title,
            bool value,
            TelegramChatMemberAdminRights Function(bool) update,
          ) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(title),
            value: value,
            onChanged: (next) => setDialogState(() => rights = update(next)),
          );
          return AlertDialog(
            title: Text(l10n.promoteMember),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    rightTile(
                      l10n.adminRightManageChat,
                      rights.canManageChat,
                      (value) => rights.copyWith(canManageChat: value),
                    ),
                    rightTile(
                      l10n.adminRightChangeInfo,
                      rights.canChangeInfo,
                      (value) => rights.copyWith(canChangeInfo: value),
                    ),
                    rightTile(
                      l10n.adminRightPostMessages,
                      rights.canPostMessages,
                      (value) => rights.copyWith(canPostMessages: value),
                    ),
                    rightTile(
                      l10n.adminRightEditMessages,
                      rights.canEditMessages,
                      (value) => rights.copyWith(canEditMessages: value),
                    ),
                    rightTile(
                      l10n.adminRightDeleteMessages,
                      rights.canDeleteMessages,
                      (value) => rights.copyWith(canDeleteMessages: value),
                    ),
                    rightTile(
                      l10n.adminRightInviteUsers,
                      rights.canInviteUsers,
                      (value) => rights.copyWith(canInviteUsers: value),
                    ),
                    rightTile(
                      l10n.adminRightRestrictMembers,
                      rights.canRestrictMembers,
                      (value) => rights.copyWith(canRestrictMembers: value),
                    ),
                    rightTile(
                      l10n.adminRightPinMessages,
                      rights.canPinMessages,
                      (value) => rights.copyWith(canPinMessages: value),
                    ),
                    rightTile(
                      l10n.adminRightManageVideoChats,
                      rights.canManageVideoChats,
                      (value) => rights.copyWith(canManageVideoChats: value),
                    ),
                    rightTile(
                      l10n.adminRightPromoteMembers,
                      rights.canPromoteMembers,
                      (value) => rights.copyWith(canPromoteMembers: value),
                    ),
                    rightTile(
                      l10n.adminRightManageTopics,
                      rights.canManageTopics,
                      (value) => rights.copyWith(canManageTopics: value),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(rights),
                child: Text(l10n.continueButton),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _memberActionLabel(
    _MemberAction action,
    AppLocalizations l10n,
  ) => switch (action) {
    _MemberAction.ban => l10n.banMember,
    _MemberAction.unban => l10n.unbanMember,
    _MemberAction.restrict => l10n.restrictMember,
    _MemberAction.unrestrict => l10n.unrestrictMember,
    _MemberAction.promote => l10n.promoteMember,
    _MemberAction.demote => l10n.demoteMember,
  };

  static String _memberActionTitle(
    _MemberAction action,
    AppLocalizations l10n,
  ) => switch (action) {
    _MemberAction.ban => l10n.banMemberTitle,
    _MemberAction.unban => l10n.unbanMemberTitle,
    _MemberAction.restrict => l10n.restrictMemberTitle,
    _MemberAction.unrestrict => l10n.unrestrictMemberTitle,
    _MemberAction.promote => l10n.promoteMemberTitle,
    _MemberAction.demote => l10n.demoteMemberTitle,
  };

  static String _memberActionExplanation(
    _MemberAction action,
    AppLocalizations l10n,
  ) => switch (action) {
    _MemberAction.ban => l10n.banMemberExplanation,
    _MemberAction.unban => l10n.unbanMemberExplanation,
    _MemberAction.restrict => l10n.restrictMemberExplanation,
    _MemberAction.unrestrict => l10n.unrestrictMemberExplanation,
    _MemberAction.promote => l10n.promoteMemberExplanation,
    _MemberAction.demote => l10n.demoteMemberExplanation,
  };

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
        if (messages.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(child: Text(l10n.noMessagesHint)),
          ),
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
    if (messages.isEmpty) {
      return Center(child: Text(appLocalizationsOf(context).noMessagesHint));
    }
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
    TelegramMediaKind.contact => Icons.contact_page_outlined,
    TelegramMediaKind.location => Icons.location_on_outlined,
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
