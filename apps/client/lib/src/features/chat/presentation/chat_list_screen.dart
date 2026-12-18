import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../src/telegram/domain/telegram_models.dart';
import '../../../telegram/application/telegram_chat_search_port.dart';
import '../../auth/application/account_unlink_controller.dart';
import '../../auth/presentation/account_unlink_dialog.dart';
import '../../payment/infrastructure/backend_payment_api.dart';
import '../../payment/presentation/payment_history_screen.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../application/chat_message_reducer.dart';
import '../domain/chat_id.dart';
import '../infrastructure/chat_shell_preferences.dart';
import 'chat_screen.dart';
import '../../../l10n/app_localizations_context.dart';
import '../../../l10n/generated/app_localizations.dart';

final class ChatThreadPresentation {
  const ChatThreadPresentation({
    required this.summary,
    this.messages = const <LocalMessageState>[],
    this.searchResultKind,
    this.searchResultMessageId,
  });

  final TelegramChatSummary summary;
  final List<LocalMessageState> messages;
  final ChatSearchResultKind? searchResultKind;
  final int? searchResultMessageId;
}

enum ChatSearchResultKind { chats, contacts, messages }

final class ChatListPresentationState {
  const ChatListPresentationState({
    required this.connectionState,
    this.account,
    this.threads = const <ChatThreadPresentation>[],
    this.searchResults = const <ChatThreadPresentation>[],
    this.isSearchingChats = false,
    this.chatSearchFailed = false,
    this.hasMoreSearchResults = false,
    this.loadingMoreSearchResults = false,
    this.subscription,
    this.paymentHistory,
    this.hasMoreChats = false,
    this.loadingMoreChats = false,
    this.initialChatsLoading = false,
    this.initialChatsFailed = false,
    this.chatFolders = const <TelegramChatFolder>[],
    this.folderThreads = const <int, List<ChatThreadPresentation>>{},
    this.folderHasMore = const <int, bool>{},
    this.loadingFolderId,
  });

  const ChatListPresentationState.disconnected()
    : this(connectionState: TelegramConnectionState.closed);

  final TelegramConnectionState connectionState;
  final TelegramAccount? account;
  final List<ChatThreadPresentation> threads;
  final List<ChatThreadPresentation> searchResults;
  final bool isSearchingChats;
  final bool chatSearchFailed;
  final bool hasMoreSearchResults;
  final bool loadingMoreSearchResults;
  final SubscriptionOverview? subscription;
  final PaymentHistory? paymentHistory;
  final bool hasMoreChats;
  final bool loadingMoreChats;
  final bool initialChatsLoading;
  final bool initialChatsFailed;
  final List<TelegramChatFolder> chatFolders;
  final Map<int, List<ChatThreadPresentation>> folderThreads;
  final Map<int, bool> folderHasMore;
  final int? loadingFolderId;
}

enum _TelegramMenuAction {
  accounts,
  addAccount,
  contacts,
  calls,
  settings,
  newStory,
  newGroup,
  savedMessages,
  money,
}

enum TelegramChatListAction {
  archive,
  unarchive,
  pin,
  unpin,
  markUnread,
  markRead,
  mute,
  unmute,
  clearHistory,
  leave,
  join,
}

final class _FocusChatSearchIntent extends Intent {
  const _FocusChatSearchIntent();
}

final class _ClearChatSearchIntent extends Intent {
  const _ClearChatSearchIntent();
}

enum _ChatSearchScope {
  chats,
  channels,
  apps,
  posts,
  media,
  files,
  links,
  music,
  voice,
}

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({
    super.key,
    this.state = const ChatListPresentationState.disconnected(),
    this.onReconnect,
    this.onConnectBackend,
    this.onOpenSettings,
    this.onOpenTelegramSettings,
    this.onOpenAccountSwitcher,
    this.onAddAccount,
    this.onOpenContacts,
    this.onOpenCalls,
    this.onNewStory,
    this.onNewGroup,
    this.onOpenSavedMessages,
    this.onOpenMoney,
    this.accountUnlink,
    this.onUnlinked,
    this.chatBuilder,
    this.onLoadMoreChats,
    this.onSearchChats,
    this.onJoinInviteLink,
    this.onLoadMoreSearchResults,
    this.onSearchFilterChanged,
    this.onSearchChatTypeChanged,
    this.onSearchDateRangeChanged,
    this.onSearchSenderChanged,
    this.onChatListAction,
    this.onRetryLoad,
    this.onCreateFolder,
    this.onLoadFolder,
    this.onDeleteFolder,
    this.onAddChatToFolder,
    this.onRemoveChatFromFolder,
    this.shellPreferences,
  });

  final ChatListPresentationState state;
  final VoidCallback? onReconnect;
  final VoidCallback? onConnectBackend;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenTelegramSettings;
  final VoidCallback? onOpenAccountSwitcher;
  final VoidCallback? onAddAccount;
  final VoidCallback? onOpenContacts;
  final VoidCallback? onOpenCalls;
  final VoidCallback? onNewStory;
  final VoidCallback? onNewGroup;
  final VoidCallback? onOpenSavedMessages;
  final VoidCallback? onOpenMoney;
  final AccountUnlinkPort? accountUnlink;
  final VoidCallback? onUnlinked;
  final Widget Function(BuildContext context, ChatThreadPresentation thread)?
  chatBuilder;
  final VoidCallback? onLoadMoreChats;
  final ValueChanged<String>? onSearchChats;
  final Future<void> Function(String inviteLink)? onJoinInviteLink;
  final ValueChanged<TelegramMessageSearchFilter>? onSearchFilterChanged;
  final ValueChanged<TelegramMessageSearchChatType>? onSearchChatTypeChanged;
  final ValueChanged<DateTimeRange?>? onSearchDateRangeChanged;
  final Future<int?> Function(String? query)? onSearchSenderChanged;
  final VoidCallback? onLoadMoreSearchResults;
  final Future<void> Function(
    ChatThreadPresentation thread,
    TelegramChatListAction action,
  )?
  onChatListAction;
  final VoidCallback? onRetryLoad;
  final Future<void> Function(String name)? onCreateFolder;
  final Future<void> Function(int folderId)? onLoadFolder;
  final Future<void> Function(int folderId)? onDeleteFolder;
  final Future<void> Function(ChatThreadPresentation thread, int folderId)?
  onAddChatToFolder;
  final Future<void> Function(ChatThreadPresentation thread, int folderId)?
  onRemoveChatFromFolder;
  final ChatShellPreferences? shellPreferences;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final accountUnavailable = state.account == null;
    final isDisconnected =
        accountUnavailable &&
        (state.connectionState == TelegramConnectionState.closed ||
            state.connectionState == TelegramConnectionState.offline);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        titleSpacing: 16,
        leading: PopupMenuButton<_TelegramMenuAction>(
          tooltip: 'Telegram menu',
          offset: const Offset(0, 8),
          constraints: const BoxConstraints.tightFor(width: 248),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.more_horiz),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          itemBuilder: (context) => [
            PopupMenuItem<_TelegramMenuAction>(
              enabled: false,
              height: 40,
              child: _TelegramMenuRow(
                icon: Icons.wb_sunny_outlined,
                label: 'Day Mode',
              ),
            ),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: false,
              height: 52,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    child: Text(
                      state.account?.displayName.isNotEmpty == true
                          ? state.account!.displayName[0].toUpperCase()
                          : '?',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.account?.displayName ?? 'Telegram',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (state.account != null) const Icon(Icons.check, size: 18),
                ],
              ),
            ),
            const PopupMenuDivider(height: 1),
            if (onOpenAccountSwitcher != null)
              PopupMenuItem<_TelegramMenuAction>(
                value: _TelegramMenuAction.accounts,
                child: _TelegramMenuRow(
                  icon: Icons.people_alt_outlined,
                  label: 'Accounts',
                ),
              ),
            if (onAddAccount != null)
              PopupMenuItem<_TelegramMenuAction>(
                value: _TelegramMenuAction.addAccount,
                child: _TelegramMenuRow(
                  icon: Icons.person_add_alt_1_outlined,
                  label: 'Add Account',
                ),
              ),
            const PopupMenuDivider(height: 1),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onOpenContacts != null,
              value: _TelegramMenuAction.contacts,
              child: _TelegramMenuRow(
                icon: Icons.person_outline,
                label: 'Contacts',
              ),
            ),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onOpenCalls != null,
              value: _TelegramMenuAction.calls,
              child: _TelegramMenuRow(
                icon: Icons.phone_outlined,
                label: 'Calls',
              ),
            ),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onOpenTelegramSettings != null,
              value: _TelegramMenuAction.settings,
              child: _TelegramMenuRow(
                icon: Icons.settings_outlined,
                label: 'Settings',
              ),
            ),
            const PopupMenuDivider(height: 1),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onNewStory != null,
              value: _TelegramMenuAction.newStory,
              child: _TelegramMenuRow(
                icon: Icons.add_circle_outline,
                label: 'New Story',
              ),
            ),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onNewGroup != null,
              value: _TelegramMenuAction.newGroup,
              child: _TelegramMenuRow(
                icon: Icons.group_outlined,
                label: 'New Group',
              ),
            ),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onOpenSavedMessages != null,
              value: _TelegramMenuAction.savedMessages,
              child: _TelegramMenuRow(
                icon: Icons.bookmark_border,
                label: 'Saved Messages',
              ),
            ),
            PopupMenuItem<_TelegramMenuAction>(
              enabled: onOpenMoney != null,
              value: _TelegramMenuAction.money,
              child: _TelegramMenuRow(
                icon: Icons.diamond_outlined,
                label: 'Money',
              ),
            ),
          ],
          onSelected: (action) {
            switch (action) {
              case _TelegramMenuAction.accounts:
                onOpenAccountSwitcher?.call();
              case _TelegramMenuAction.addAccount:
                onAddAccount?.call();
              case _TelegramMenuAction.contacts:
                onOpenContacts?.call();
              case _TelegramMenuAction.calls:
                onOpenCalls?.call();
              case _TelegramMenuAction.settings:
                onOpenTelegramSettings?.call();
              case _TelegramMenuAction.newStory:
                onNewStory?.call();
              case _TelegramMenuAction.newGroup:
                onNewGroup?.call();
              case _TelegramMenuAction.savedMessages:
                onOpenSavedMessages?.call();
              case _TelegramMenuAction.money:
                onOpenMoney?.call();
            }
          },
        ),
        title: Text(l10n.chatListTitle),
        actions: [
          if (state.account != null &&
              state.subscription == null &&
              onConnectBackend != null)
            IconButton(
              onPressed: onConnectBackend,
              tooltip: l10n.connectService,
              icon: const Icon(Icons.cloud_off_outlined),
            ),
          if (state.account != null && state.paymentHistory != null)
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PaymentHistoryScreen(history: state.paymentHistory!),
                ),
              ),
              tooltip: l10n.invoiceHistory,
              icon: const Icon(Icons.receipt_long_outlined),
            ),
          if (state.account != null && accountUnlink != null)
            IconButton(
              onPressed: () => _unlink(context),
              tooltip: l10n.unlinkAccount,
              icon: const Icon(Icons.link_off_outlined),
            ),
          IconButton(
            onPressed: onOpenSettings,
            tooltip: l10n.settings,
            icon: const Icon(Icons.tune_outlined),
          ),
          if (onOpenAccountSwitcher != null)
            IconButton(
              onPressed: onOpenAccountSwitcher,
              tooltip: 'Telegram accounts',
              icon: const Icon(Icons.account_circle_outlined),
            ),
        ],
      ),
      body: isDisconnected
          ? _DisconnectedState(onReconnect: onReconnect)
          : accountUnavailable
          ? _LoadingAccountState(
              failed: state.initialChatsFailed,
              onRetry: onRetryLoad,
            )
          : _ConnectedChatList(
              state: state,
              chatBuilder: chatBuilder,
              onLoadMoreChats: onLoadMoreChats,
              onSearchChats: onSearchChats,
              onJoinInviteLink: onJoinInviteLink,
              onSearchFilterChanged: onSearchFilterChanged,
              onSearchChatTypeChanged: onSearchChatTypeChanged,
              onSearchDateRangeChanged: onSearchDateRangeChanged,
              onSearchSenderChanged: onSearchSenderChanged,
              onLoadMoreSearchResults: onLoadMoreSearchResults,
              onChatListAction: onChatListAction,
              onRetryLoad: onRetryLoad,
              onCreateFolder: onCreateFolder,
              onLoadFolder: onLoadFolder,
              onDeleteFolder: onDeleteFolder,
              onAddChatToFolder: onAddChatToFolder,
              onRemoveChatFromFolder: onRemoveChatFromFolder,
              shellPreferences: shellPreferences,
            ),
    );
  }

  Future<void> _unlink(BuildContext context) async {
    final result = await showAccountUnlinkDialog(
      context: context,
      unlink: accountUnlink!,
    );
    if (result?.telegramDeletion?.isComplete ?? false) onUnlinked?.call();
  }
}

final class _TelegramMenuRow extends StatelessWidget {
  const _TelegramMenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20),
      const SizedBox(width: 12),
      Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
    ],
  );
}

class _LoadingAccountState extends StatelessWidget {
  const _LoadingAccountState({required this.failed, this.onRetry});

  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!failed) const CircularProgressIndicator(),
          if (!failed) const SizedBox(height: 16),
          Text(failed ? l10n.chatListLoadFailed : l10n.loadingChats),
          if (failed && onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ],
      ),
    );
  }
}

class _DisconnectedState extends StatelessWidget {
  const _DisconnectedState({this.onReconnect});

  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 40),
            const SizedBox(height: 16),
            Text(
              appLocalizationsOf(context).telegramNotConnected,
              textAlign: TextAlign.center,
            ),
            if (onReconnect != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onReconnect,
                icon: const Icon(Icons.login),
                label: Text(appLocalizationsOf(context).connectTelegram),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConnectedChatList extends StatefulWidget {
  const _ConnectedChatList({
    required this.state,
    this.chatBuilder,
    this.onLoadMoreChats,
    this.onSearchChats,
    this.onJoinInviteLink,
    this.onSearchFilterChanged,
    this.onSearchChatTypeChanged,
    this.onSearchDateRangeChanged,
    this.onSearchSenderChanged,
    this.onLoadMoreSearchResults,
    this.onChatListAction,
    this.onRetryLoad,
    this.onCreateFolder,
    this.onLoadFolder,
    this.onDeleteFolder,
    this.onAddChatToFolder,
    this.onRemoveChatFromFolder,
    this.shellPreferences,
  });

  final ChatListPresentationState state;
  final Widget Function(BuildContext context, ChatThreadPresentation thread)?
  chatBuilder;
  final VoidCallback? onLoadMoreChats;
  final ValueChanged<String>? onSearchChats;
  final Future<void> Function(String inviteLink)? onJoinInviteLink;
  final ValueChanged<TelegramMessageSearchFilter>? onSearchFilterChanged;
  final ValueChanged<TelegramMessageSearchChatType>? onSearchChatTypeChanged;
  final ValueChanged<DateTimeRange?>? onSearchDateRangeChanged;
  final Future<int?> Function(String? query)? onSearchSenderChanged;
  final VoidCallback? onLoadMoreSearchResults;
  final Future<void> Function(
    ChatThreadPresentation thread,
    TelegramChatListAction action,
  )?
  onChatListAction;
  final VoidCallback? onRetryLoad;
  final Future<void> Function(String name)? onCreateFolder;
  final Future<void> Function(int folderId)? onLoadFolder;
  final Future<void> Function(int folderId)? onDeleteFolder;
  final Future<void> Function(ChatThreadPresentation thread, int folderId)?
  onAddChatToFolder;
  final Future<void> Function(ChatThreadPresentation thread, int folderId)?
  onRemoveChatFromFolder;
  final ChatShellPreferences? shellPreferences;

  @override
  State<_ConnectedChatList> createState() => _ConnectedChatListState();
}

class _ConnectedChatListState extends State<_ConnectedChatList> {
  static const double _desktopSplitBreakpoint = 900;
  static const double _minimumChatListWidth = 260;
  static const double _minimumConversationWidth = 400;

  double _chatListWidth = 360;
  Timer? _widthSaveTimer;
  bool _hasUserResized = false;
  late final ChatShellPreferences _shellPreferences =
      widget.shellPreferences ?? FileChatShellPreferences();
  bool _showArchived = false;
  int? _selectedFolderId;
  ChatId? _selectedChatId;
  String _searchQuery = '';
  _ChatSearchScope _searchScope = _ChatSearchScope.chats;
  DateTimeRange? _searchDateRange;
  String? _searchSenderQuery;
  late final ScrollController _chatScrollController = ScrollController(
    onAttach: (_) => _chatScrollController.addListener(_maybeLoadMoreChats),
  );
  late final TextEditingController _searchController = TextEditingController();
  late final FocusNode _searchFocusNode = FocusNode(debugLabel: 'chat-search');

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_handleSearchFocusChange);
    unawaited(_restoreChatListWidth());
  }

  @override
  void dispose() {
    _widthSaveTimer?.cancel();
    _searchFocusNode.removeListener(_handleSearchFocusChange);
    _chatScrollController
      ..removeListener(_maybeLoadMoreChats)
      ..dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _handleSearchFocusChange() {
    if (mounted) setState(() {});
  }

  bool get _showSearchFilters =>
      _searchFocusNode.hasFocus || _searchQuery.trim().isNotEmpty;

  void _maybeLoadMoreChats() {
    if (!_chatScrollController.hasClients ||
        widget.onLoadMoreChats == null ||
        widget.state.loadingMoreChats ||
        !widget.state.hasMoreChats ||
        _showArchived ||
        _selectedFolderId != null ||
        _searchQuery.trim().isNotEmpty) {
      return;
    }
    final position = _chatScrollController.position;
    if (position.maxScrollExtent - position.pixels <= 240) {
      widget.onLoadMoreChats!();
    }
  }

  Future<void> _restoreChatListWidth() async {
    final stored = await _shellPreferences.readChatListWidth();
    if (!mounted || _hasUserResized || stored == null || !stored.isFinite) {
      return;
    }
    setState(
      () =>
          _chatListWidth = stored.clamp(_minimumChatListWidth, 720).toDouble(),
    );
  }

  void _scheduleWidthSave() {
    _widthSaveTimer?.cancel();
    _widthSaveTimer = Timer(const Duration(milliseconds: 250), () {
      unawaited(_shellPreferences.writeChatListWidth(_chatListWidth));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final state = widget.state;
    final activeThreads = state.threads
        .where((thread) => !thread.summary.isArchived)
        .toList(growable: false);
    final archivedThreads = state.threads
        .where((thread) => thread.summary.isArchived)
        .toList(growable: false);
    final savedMessagesThread = state.threads
        .where((thread) => thread.summary.isSavedMessages)
        .firstOrNull;
    final searching = _searchQuery.trim().isNotEmpty;
    final selectedFolder = _selectedFolderId;
    final folderThreads = selectedFolder == null
        ? const <ChatThreadPresentation>[]
        : state.folderThreads[selectedFolder] ??
              const <ChatThreadPresentation>[];
    final displayedThreads =
        (searching
                ? state.searchResults
                : selectedFolder != null
                ? folderThreads
                : (_showArchived ? archivedThreads : activeThreads))
            .where((thread) => !thread.summary.isSavedMessages)
            .where(
              (thread) => searching
                  ? _matchesSearchScope(thread)
                  : _matchesSearch(thread),
            )
            .toList(growable: false);
    final selectedThread = _selectedThread(activeThreads);
    final isOffline = state.connectionState == TelegramConnectionState.offline;
    return _buildKeyboardShell(
      Column(
        children: [
          if (state.connectionState == TelegramConnectionState.connecting)
            const LinearProgressIndicator(),
          if (isOffline)
            MaterialBanner(
              content: Text(l10n.offline),
              actions: const [SizedBox.shrink()],
            ),
          if (state.initialChatsLoading) const LinearProgressIndicator(),
          if (state.initialChatsFailed)
            MaterialBanner(
              content: Text(l10n.chatListLoadFailed),
              actions: [
                TextButton.icon(
                  onPressed: widget.onRetryLoad,
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop =
                    constraints.maxWidth >= _desktopSplitBreakpoint;
                final maximumChatListWidth = math.max(
                  _minimumChatListWidth,
                  constraints.maxWidth - _minimumConversationWidth,
                );
                final effectiveChatListWidth = _chatListWidth
                    .clamp(_minimumChatListWidth, maximumChatListWidth)
                    .toDouble();
                final chatPane = _buildChatPane(context, selectedThread, l10n);
                final listPane = _buildListPane(
                  context,
                  displayedThreads: displayedThreads,
                  archivedCount: archivedThreads.length,
                  selectedThread: selectedThread,
                  savedMessagesThread:
                      _showArchived ||
                          savedMessagesThread == null ||
                          !_matchesSearch(savedMessagesThread)
                      ? null
                      : savedMessagesThread,
                  isDesktop: isDesktop,
                  onSearchChats: widget.onSearchChats,
                  onSearchFilterChanged: widget.onSearchFilterChanged,
                  onSearchChatTypeChanged: widget.onSearchChatTypeChanged,
                  onLoadMoreSearchResults: widget.onLoadMoreSearchResults,
                  l10n: l10n,
                  selectedFolder: selectedFolder == null
                      ? null
                      : state.chatFolders
                            .where((folder) => folder.id == selectedFolder)
                            .firstOrNull,
                  onCreateFolder: widget.onCreateFolder,
                  onLoadFolder: widget.onLoadFolder,
                  onDeleteFolder: widget.onDeleteFolder,
                  onAddChatToFolder: widget.onAddChatToFolder,
                  onRemoveChatFromFolder: widget.onRemoveChatFromFolder,
                );
                if (!isDesktop) return listPane;
                return Row(
                  children: [
                    SizedBox(width: effectiveChatListWidth, child: listPane),
                    GestureDetector(
                      key: const ValueKey<String>('chat-list-resize-handle'),
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) {
                        final maximum =
                            constraints.maxWidth - _minimumConversationWidth;
                        setState(() {
                          _hasUserResized = true;
                          _chatListWidth = (_chatListWidth + details.delta.dx)
                              .clamp(_minimumChatListWidth, maximum)
                              .toDouble();
                        });
                        _scheduleWidthSave();
                      },
                      child: MouseRegion(
                        cursor: SystemMouseCursors.resizeColumn,
                        child: SizedBox(width: 12, height: double.infinity),
                      ),
                    ),
                    Expanded(child: chatPane),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyboardShell(Widget child) => Shortcuts(
    shortcuts: const <ShortcutActivator, Intent>{
      SingleActivator(LogicalKeyboardKey.keyF, control: true):
          _FocusChatSearchIntent(),
      SingleActivator(LogicalKeyboardKey.keyF, meta: true):
          _FocusChatSearchIntent(),
      SingleActivator(LogicalKeyboardKey.escape): _ClearChatSearchIntent(),
    },
    child: Actions(
      actions: <Type, Action<Intent>>{
        _FocusChatSearchIntent: CallbackAction<_FocusChatSearchIntent>(
          onInvoke: (_) {
            _searchFocusNode.requestFocus();
            return null;
          },
        ),
        _ClearChatSearchIntent: CallbackAction<_ClearChatSearchIntent>(
          onInvoke: (_) {
            if (_searchQuery.isEmpty) return null;
            _searchController.clear();
            setState(() => _searchQuery = '');
            widget.onSearchChats?.call('');
            return null;
          },
        ),
      },
      child: Focus(autofocus: true, child: FocusTraversalGroup(child: child)),
    ),
  );

  bool _matchesSearch(ChatThreadPresentation thread) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    final title =
        (thread.summary.isSavedMessages
                ? appLocalizationsOf(context).savedMessages
                : thread.summary.title)
            .toLowerCase();
    final preview = _threadPreview(
      thread,
      appLocalizationsOf(context),
    ).toLowerCase();
    return title.contains(query) || preview.contains(query);
  }

  bool _matchesSearchScope(ChatThreadPresentation thread) {
    final kind = thread.searchResultKind;
    return switch (_searchScope) {
      _ChatSearchScope.chats =>
        (kind == ChatSearchResultKind.chats ||
                kind == ChatSearchResultKind.contacts) &&
            thread.summary.kind != TelegramChatKind.channel,
      _ChatSearchScope.channels =>
        kind == ChatSearchResultKind.chats &&
            thread.summary.kind == TelegramChatKind.channel,
      _ChatSearchScope.apps =>
        kind == ChatSearchResultKind.chats &&
            thread.summary.kind == TelegramChatKind.privateChat,
      _ChatSearchScope.posts =>
        kind == ChatSearchResultKind.messages &&
            thread.summary.kind == TelegramChatKind.channel,
      _ChatSearchScope.media ||
      _ChatSearchScope.files ||
      _ChatSearchScope.links ||
      _ChatSearchScope.music ||
      _ChatSearchScope.voice => kind == ChatSearchResultKind.messages,
    };
  }

  void _selectSearchScope(_ChatSearchScope scope) {
    setState(() => _searchScope = scope);
    final configuration = switch (scope) {
      _ChatSearchScope.chats => (
        filter: TelegramMessageSearchFilter.all,
        chatType: TelegramMessageSearchChatType.all,
      ),
      _ChatSearchScope.channels => (
        filter: TelegramMessageSearchFilter.all,
        chatType: TelegramMessageSearchChatType.channel,
      ),
      _ChatSearchScope.apps => (
        filter: TelegramMessageSearchFilter.all,
        chatType: TelegramMessageSearchChatType.privateChat,
      ),
      _ChatSearchScope.posts => (
        filter: TelegramMessageSearchFilter.all,
        chatType: TelegramMessageSearchChatType.channel,
      ),
      _ChatSearchScope.media => (
        filter: TelegramMessageSearchFilter.photoAndVideo,
        chatType: TelegramMessageSearchChatType.all,
      ),
      _ChatSearchScope.files => (
        filter: TelegramMessageSearchFilter.document,
        chatType: TelegramMessageSearchChatType.all,
      ),
      _ChatSearchScope.links => (
        filter: TelegramMessageSearchFilter.url,
        chatType: TelegramMessageSearchChatType.all,
      ),
      _ChatSearchScope.music => (
        filter: TelegramMessageSearchFilter.audio,
        chatType: TelegramMessageSearchChatType.all,
      ),
      _ChatSearchScope.voice => (
        filter: TelegramMessageSearchFilter.voiceNote,
        chatType: TelegramMessageSearchChatType.all,
      ),
    };
    widget.onSearchFilterChanged?.call(configuration.filter);
    widget.onSearchChatTypeChanged?.call(configuration.chatType);
  }

  String _searchScopeLabel(_ChatSearchScope scope) => switch (scope) {
    _ChatSearchScope.chats => 'Chats',
    _ChatSearchScope.channels => 'Channels',
    _ChatSearchScope.apps => 'Apps',
    _ChatSearchScope.posts => 'Posts',
    _ChatSearchScope.media => 'Media',
    _ChatSearchScope.files => 'Files',
    _ChatSearchScope.links => 'Links',
    _ChatSearchScope.music => 'Music',
    _ChatSearchScope.voice => 'Voice',
  };

  Future<void> _joinInviteLink(String rawInviteLink) async {
    final callback = widget.onJoinInviteLink;
    if (callback == null) return;
    try {
      await callback(rawInviteLink.trim());
      if (mounted) {
        _searchController.clear();
        setState(() => _searchQuery = '');
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(appLocalizationsOf(context).chatActionFailed)),
        );
      }
    }
  }

  static bool _looksLikeInviteLink(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.startsWith('https://t.me/+') ||
        normalized.startsWith('https://t.me/joinchat/') ||
        normalized.startsWith('t.me/+') ||
        normalized.startsWith('t.me/joinchat/');
  }

  Future<void> _openSearchSenderFilter(AppLocalizations l10n) async {
    final controller = TextEditingController(text: _searchSenderQuery ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.usernameLabel),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.usernameLabel),
          onSubmitted: (_) =>
              Navigator.of(dialogContext).pop(controller.text.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(l10n.continueButton),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (!mounted || value == null || widget.onSearchSenderChanged == null) {
      return;
    }
    final normalized = value.trim();
    final resolved = await widget.onSearchSenderChanged!(
      normalized.isEmpty ? null : normalized,
    );
    if (!mounted) return;
    setState(() => _searchSenderQuery = resolved == null ? null : normalized);
  }

  Future<void> _openSearchDateFilter() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2013),
      lastDate: DateTime.now(),
      initialDateRange: _searchDateRange,
    );
    if (!mounted) return;
    setState(() => _searchDateRange = range);
    widget.onSearchDateRangeChanged?.call(range);
  }

  ChatThreadPresentation? _selectedThread(
    List<ChatThreadPresentation> activeThreads,
  ) {
    for (final thread in widget.state.threads) {
      if (thread.summary.chatId == _selectedChatId) return thread;
    }
    return activeThreads.isEmpty ? null : activeThreads.first;
  }

  Widget _buildListPane(
    BuildContext context, {
    required List<ChatThreadPresentation> displayedThreads,
    required int archivedCount,
    required ChatThreadPresentation? selectedThread,
    required ChatThreadPresentation? savedMessagesThread,
    required bool isDesktop,
    required ValueChanged<String>? onSearchChats,
    required ValueChanged<TelegramMessageSearchFilter>? onSearchFilterChanged,
    required ValueChanged<TelegramMessageSearchChatType>?
    onSearchChatTypeChanged,
    required VoidCallback? onLoadMoreSearchResults,
    required AppLocalizations l10n,
    required TelegramChatFolder? selectedFolder,
    required Future<void> Function(String name)? onCreateFolder,
    required Future<void> Function(int folderId)? onLoadFolder,
    required Future<void> Function(int folderId)? onDeleteFolder,
    required Future<void> Function(ChatThreadPresentation thread, int folderId)?
    onAddChatToFolder,
    required Future<void> Function(ChatThreadPresentation thread, int folderId)?
    onRemoveChatFromFolder,
  }) {
    final colors = Theme.of(context).colorScheme;
    final state = widget.state;
    final searching = _searchQuery.trim().isNotEmpty;
    Widget buildThreadRow(ChatThreadPresentation thread) {
      final hasDraft = thread.summary.draftText?.trim().isNotEmpty ?? false;
      final selected =
          isDesktop && thread.summary.chatId == selectedThread?.summary.chatId;
      return _ChatListRow(
        key: ValueKey<String>(
          'chat-row-${thread.searchResultKind?.name ?? 'normal'}-${thread.summary.chatId.value}-${thread.searchResultMessageId ?? ''}',
        ),
        selected: selected,
        onSecondaryTapDown: (details) => _showChatContextMenu(
          context,
          thread,
          isDesktop,
          details.globalPosition,
          folderId: selectedFolder?.id,
        ),
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 3,
          ),
          minVerticalPadding: 4,
          leading: _ConnectedChatListState._chatAvatar(thread.summary),
          title: Text(
            thread.summary.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            _threadPreview(thread, l10n),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: hasDraft
                ? TextStyle(color: colors.error, fontWeight: FontWeight.w600)
                : null,
          ),
          trailing: _chatRowTrailing(context, thread.summary),
          onTap: () => _openThread(context, thread, isDesktop),
        ),
      );
    }

    final searchRows = <Widget>[];
    if (searching) {
      ChatSearchResultKind? previousKind;
      for (final thread in displayedThreads) {
        final kind = thread.searchResultKind;
        if (kind != null && kind != previousKind) {
          final label = switch (kind) {
            ChatSearchResultKind.chats => l10n.searchChatsSection,
            ChatSearchResultKind.contacts => l10n.searchContactsSection,
            ChatSearchResultKind.messages => l10n.searchMessagesSection,
          };
          searchRows.add(
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 4),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: Theme.of(context).colorScheme.primary),
              ),
            ),
          );
          previousKind = kind;
        }
        searchRows.add(buildThreadRow(thread));
      }
      if (state.hasMoreSearchResults && onLoadMoreSearchResults != null) {
        searchRows.add(
          TextButton(
            key: const ValueKey<String>('load-more-search-results'),
            onPressed: state.loadingMoreSearchResults
                ? null
                : onLoadMoreSearchResults,
            child: Text(
              state.loadingMoreSearchResults
                  ? l10n.loadingChats
                  : l10n.loadMoreChats,
            ),
          ),
        );
      }
    }
    return Column(
      children: [
        if (_showArchived)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.chatListTitle,
                  onPressed: () => setState(() => _showArchived = false),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Text(
                    l10n.archiveFolderTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          )
        else if (selectedFolder != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.chatListTitle,
                  onPressed: () => setState(() => _selectedFolderId = null),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Text(
                    selectedFolder.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: l10n.deleteChatFolder,
                  onPressed: onDeleteFolder == null
                      ? null
                      : () => _confirmDeleteFolder(
                          selectedFolder,
                          onDeleteFolder,
                        ),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          )
        else
          _AccountHeader(
            account: state.account!,
            subscription: state.subscription,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: TextField(
            key: const ValueKey<String>('chat-search-field'),
            controller: _searchController,
            focusNode: _searchFocusNode,
            onChanged: (value) {
              setState(() => _searchQuery = value);
              onSearchChats?.call(value);
            },
            decoration: InputDecoration(
              hintText: l10n.searchChatsHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.cancel,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                        onSearchChats?.call('');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: colors.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: colors.primary, width: 1.2),
              ),
            ),
          ),
        ),
        if (_looksLikeInviteLink(_searchQuery) &&
            widget.onJoinInviteLink != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: TextButton.icon(
                key: const ValueKey<String>('join-invite-link'),
                onPressed: () => _joinInviteLink(_searchQuery),
                icon: const Icon(Icons.group_add_outlined),
                label: Text(l10n.joinChat),
              ),
            ),
          ),
        if (_showSearchFilters)
          SizedBox(
            height: 38,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final scope in _ChatSearchScope.values) ...[
                    if (scope != _ChatSearchScope.chats)
                      const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(_searchScopeLabel(scope)),
                      selected: _searchScope == scope,
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.surfaceContainerHighest,
                      labelStyle: TextStyle(
                        color: _searchScope == scope
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onSelected: (_) => _selectSearchScope(scope),
                    ),
                  ],
                  if (widget.onSearchDateRangeChanged != null ||
                      widget.onSearchSenderChanged != null) ...[
                    const SizedBox(width: 6),
                    if (widget.onSearchDateRangeChanged != null)
                      IconButton(
                        tooltip: l10n.searchFilter,
                        color: _searchDateRange == null
                            ? null
                            : Theme.of(context).colorScheme.primary,
                        icon: const Icon(Icons.date_range_outlined),
                        onPressed: _openSearchDateFilter,
                      ),
                    if (widget.onSearchSenderChanged != null)
                      IconButton(
                        tooltip: l10n.usernameLabel,
                        color: _searchSenderQuery == null
                            ? null
                            : Theme.of(context).colorScheme.primary,
                        icon: const Icon(Icons.person_search_outlined),
                        onPressed: () => _openSearchSenderFilter(l10n),
                      ),
                  ],
                ],
              ),
            ),
          ),
        if (!_showArchived && selectedFolder == null && !searching)
          Wrap(
            alignment: WrapAlignment.start,
            children: [
              for (final folder in state.chatFolders)
                TextButton.icon(
                  key: ValueKey<String>('chat-folder-${folder.id}'),
                  onPressed: () {
                    setState(() => _selectedFolderId = folder.id);
                    onLoadFolder?.call(folder.id);
                  },
                  icon: const Icon(Icons.folder_outlined),
                  label: Text(folder.name),
                ),
              IconButton(
                key: const ValueKey<String>('create-chat-folder'),
                tooltip: l10n.createChatFolder,
                onPressed: onCreateFolder == null
                    ? null
                    : () => _createFolder(onCreateFolder),
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
            ],
          ),
        if (!_showArchived && savedMessagesThread != null)
          ListTile(
            key: const ValueKey<String>('saved-messages-chat-row'),
            selected:
                isDesktop &&
                savedMessagesThread.summary.chatId ==
                    selectedThread?.summary.chatId,
            leading: const CircleAvatar(child: Icon(Icons.bookmark)),
            title: Text(l10n.savedMessages),
            subtitle: Text(_threadPreview(savedMessagesThread, l10n)),
            trailing: savedMessagesThread.summary.unreadCount > 0
                ? CircleAvatar(
                    radius: 12,
                    child: Text(
                      '${savedMessagesThread.summary.unreadCount}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  )
                : null,
            onTap: () => _openThread(context, savedMessagesThread, isDesktop),
          ),
        if (!_showArchived && archivedCount > 0)
          ListTile(
            key: const ValueKey<String>('archive-folder-row'),
            leading: const CircleAvatar(child: Icon(Icons.archive_outlined)),
            title: Text(l10n.archiveFolderTitle),
            trailing: Text('$archivedCount'),
            onTap: () => setState(() => _showArchived = true),
          ),
        if (state.isSearchingChats && _searchQuery.trim().isNotEmpty)
          const LinearProgressIndicator(),
        if (selectedFolder != null &&
            state.loadingFolderId == selectedFolder.id)
          const LinearProgressIndicator(),
        Expanded(
          child: state.chatSearchFailed && _searchQuery.trim().isNotEmpty
              ? Center(child: Text(l10n.chatListLoadFailed))
              : displayedThreads.isEmpty &&
                    (searching ? !state.isSearchingChats : !state.hasMoreChats)
              ? Center(child: Text(l10n.noChats))
              : searching
              ? ListView(children: searchRows)
              : ListView.builder(
                  controller: _chatScrollController,
                  itemCount:
                      displayedThreads.length +
                      (!searching &&
                              state.hasMoreChats &&
                              widget.onLoadMoreChats != null
                          ? 1
                          : 0),
                  itemBuilder: (context, index) {
                    if (index == displayedThreads.length) {
                      return TextButton(
                        key: const ValueKey<String>('load-more-chats'),
                        onPressed: state.loadingMoreChats
                            ? null
                            : widget.onLoadMoreChats,
                        child: Text(
                          state.loadingMoreChats
                              ? l10n.loadingChats
                              : l10n.loadMoreChats,
                        ),
                      );
                    }
                    final thread = displayedThreads[index];
                    return buildThreadRow(thread);
                  },
                ),
        ),
        if (selectedFolder != null &&
            state.folderHasMore[selectedFolder.id] == true)
          TextButton.icon(
            onPressed: state.loadingFolderId == selectedFolder.id
                ? null
                : () => onLoadFolder?.call(selectedFolder.id),
            icon: const Icon(Icons.expand_more),
            label: Text(l10n.loadMoreChats),
          ),
      ],
    );
  }

  Widget _buildChatPane(
    BuildContext context,
    ChatThreadPresentation? thread,
    AppLocalizations l10n,
  ) {
    if (thread == null) {
      return Center(child: Text(l10n.noChats));
    }
    return KeyedSubtree(
      key: ValueKey<ChatId>(thread.summary.chatId),
      child:
          widget.chatBuilder?.call(context, thread) ??
          ChatScreen(
            title: thread.summary.isSavedMessages
                ? l10n.savedMessages
                : thread.summary.title,
            chatKind: thread.summary.kind,
            avatarLocalPath: thread.summary.avatarLocalPath,
            connectionState: widget.state.connectionState,
            messages: thread.messages,
          ),
    );
  }

  Widget? _chatRowTrailing(BuildContext context, TelegramChatSummary summary) {
    final hasBadge = summary.unreadCount > 0;
    final hasStateIcon = summary.isPinned || summary.isMuted;
    final timestamp = summary.lastActivityUnixMilliseconds > 0
        ? DateTime.fromMillisecondsSinceEpoch(
            summary.lastActivityUnixMilliseconds,
          )
        : null;
    if (!hasBadge && !hasStateIcon && timestamp == null) {
      return null;
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (timestamp != null)
          Text(
            _formatChatTime(context, timestamp),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (summary.isPinned)
              Icon(
                Icons.push_pin,
                size: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            if (summary.isMuted)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.notifications_off_outlined,
                  size: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            if (hasBadge)
              Padding(
                padding: const EdgeInsets.only(left: 5),
                child: CircleAvatar(
                  radius: 11,
                  child: Text(
                    summary.unreadCount > 99 ? '99+' : '${summary.unreadCount}',
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  static String _formatChatTime(BuildContext context, DateTime timestamp) {
    final now = DateTime.now();
    if (timestamp.year == now.year &&
        timestamp.month == now.month &&
        timestamp.day == now.day) {
      return MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(timestamp),
        alwaysUse24HourFormat: true,
      );
    }
    if (timestamp.year == now.year) {
      return '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}';
    }
    return '${timestamp.year}';
  }

  void _openThread(
    BuildContext context,
    ChatThreadPresentation thread,
    bool isDesktop,
  ) {
    if (isDesktop) {
      setState(() {
        _selectedChatId = thread.summary.chatId;
      });
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            widget.chatBuilder?.call(context, thread) ??
            ChatScreen(
              title: thread.summary.isSavedMessages
                  ? appLocalizationsOf(context).savedMessages
                  : thread.summary.title,
              chatKind: thread.summary.kind,
              avatarLocalPath: thread.summary.avatarLocalPath,
              connectionState: widget.state.connectionState,
              messages: thread.messages,
            ),
      ),
    );
  }

  Future<void> _showChatContextMenu(
    BuildContext context,
    ChatThreadPresentation thread,
    bool isDesktop,
    Offset position, {
    int? folderId,
  }) async {
    final actions =
        widget.onChatListAction == null || thread.summary.isSavedMessages
        ? const <TelegramChatListAction>[]
        : <TelegramChatListAction>[
            thread.summary.isArchived
                ? TelegramChatListAction.unarchive
                : TelegramChatListAction.archive,
            thread.summary.isPinned
                ? TelegramChatListAction.unpin
                : TelegramChatListAction.pin,
            thread.summary.isMarkedUnread
                ? TelegramChatListAction.markRead
                : TelegramChatListAction.markUnread,
            thread.summary.isMuted
                ? TelegramChatListAction.unmute
                : TelegramChatListAction.mute,
            TelegramChatListAction.clearHistory,
            if (thread.summary.kind == TelegramChatKind.basicGroup ||
                thread.summary.kind == TelegramChatKind.supergroup ||
                thread.summary.kind == TelegramChatKind.channel)
              if (thread.searchResultKind == ChatSearchResultKind.chats &&
                  !thread.summary.isInChatList)
                TelegramChatListAction.join
              else
                TelegramChatListAction.leave,
          ];
    final action = await showMenu<Object>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        MediaQuery.sizeOf(context).width - position.dx,
        MediaQuery.sizeOf(context).height - position.dy,
      ),
      items: [
        PopupMenuItem(
          value: _ChatContextAction.open,
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_outline, size: 20),
              const SizedBox(width: 12),
              Text(appLocalizationsOf(context).openChat),
            ],
          ),
        ),
        PopupMenuItem(
          value: _ChatContextAction.copyName,
          child: Row(
            children: [
              const Icon(Icons.copy_outlined, size: 20),
              const SizedBox(width: 12),
              Text(appLocalizationsOf(context).copyMessage),
            ],
          ),
        ),
        for (final action in actions)
          PopupMenuItem<Object>(
            value: action,
            child: Row(
              children: [
                Icon(_chatActionIcon(action), size: 20),
                const SizedBox(width: 12),
                Text(_chatActionLabel(action, appLocalizationsOf(context))),
              ],
            ),
          ),
        if (widget.onAddChatToFolder != null &&
            widget.state.chatFolders.isNotEmpty &&
            !thread.summary.isSavedMessages)
          PopupMenuItem(
            value: _ChatContextAction.addToFolder,
            child: Row(
              children: [
                const Icon(Icons.drive_file_move_outlined, size: 20),
                const SizedBox(width: 12),
                Text(appLocalizationsOf(context).addToChatFolder),
              ],
            ),
          ),
        if (folderId != null && widget.onRemoveChatFromFolder != null)
          PopupMenuItem(
            value: _ChatContextAction.removeFromFolder,
            child: Row(
              children: [
                const Icon(Icons.folder_off_outlined, size: 20),
                const SizedBox(width: 12),
                Text(appLocalizationsOf(context).removeFromChatFolder),
              ],
            ),
          ),
      ],
    );
    if (!context.mounted || action == null) return;
    if (action == _ChatContextAction.open) {
      _openThread(context, thread, isDesktop);
    } else if (action == _ChatContextAction.copyName) {
      await Clipboard.setData(ClipboardData(text: thread.summary.title));
    } else if (action == _ChatContextAction.addToFolder) {
      final folderId = await showDialog<int>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(appLocalizationsOf(context).addToChatFolder),
          children: [
            for (final folder in widget.state.chatFolders)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(folder.id),
                child: Text(folder.name),
              ),
          ],
        ),
      );
      if (folderId == null || !context.mounted) return;
      try {
        await widget.onAddChatToFolder?.call(thread, folderId);
      } on Object {
        if (context.mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(appLocalizationsOf(context).chatActionFailed),
            ),
          );
        }
      }
    } else if (action == _ChatContextAction.removeFromFolder &&
        folderId != null) {
      try {
        await widget.onRemoveChatFromFolder?.call(thread, folderId);
      } on Object {
        if (context.mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(appLocalizationsOf(context).chatActionFailed),
            ),
          );
        }
      }
    } else if (action == TelegramChatListAction.clearHistory) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(appLocalizationsOf(context).clearChatHistory),
          content: Text(
            appLocalizationsOf(context).clearChatHistoryExplanation,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(appLocalizationsOf(context).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(appLocalizationsOf(context).clearChatHistory),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      await _runListAction(
        context,
        thread,
        TelegramChatListAction.clearHistory,
      );
    } else if (action == TelegramChatListAction.leave) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(appLocalizationsOf(context).leaveChatTitle),
          content: Text(appLocalizationsOf(context).leaveChatExplanation),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(appLocalizationsOf(context).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(appLocalizationsOf(context).leaveChat),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      await _runListAction(context, thread, TelegramChatListAction.leave);
    } else if (action == TelegramChatListAction.join) {
      await _runListAction(context, thread, TelegramChatListAction.join);
    } else if (action is TelegramChatListAction) {
      await _runListAction(context, thread, action);
    }
  }

  Future<void> _runListAction(
    BuildContext context,
    ChatThreadPresentation thread,
    TelegramChatListAction action,
  ) async {
    try {
      await widget.onChatListAction?.call(thread, action);
    } on Object {
      if (context.mounted) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.showSnackBar(
          SnackBar(content: Text(appLocalizationsOf(context).chatActionFailed)),
        );
      }
    }
  }

  Future<void> _createFolder(
    Future<void> Function(String name) createFolder,
  ) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appLocalizationsOf(context).createChatFolder),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 12,
          decoration: InputDecoration(
            labelText: appLocalizationsOf(context).chatFolderName,
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(appLocalizationsOf(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(appLocalizationsOf(context).createChatFolder),
          ),
        ],
      ),
    );
    controller.dispose();
    final normalized = name?.trim() ?? '';
    if (normalized.isEmpty) return;
    try {
      await createFolder(normalized);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(appLocalizationsOf(context).chatActionFailed)),
        );
      }
    }
  }

  Future<void> _confirmDeleteFolder(
    TelegramChatFolder folder,
    Future<void> Function(int folderId) deleteFolder,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appLocalizationsOf(context).deleteChatFolder),
        content: Text(appLocalizationsOf(context).deleteChatFolderExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(appLocalizationsOf(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(appLocalizationsOf(context).deleteChatFolder),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await deleteFolder(folder.id);
      if (mounted) setState(() => _selectedFolderId = null);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(appLocalizationsOf(context).chatActionFailed)),
        );
      }
    }
  }

  static String _chatActionLabel(
    TelegramChatListAction action,
    AppLocalizations l10n,
  ) => switch (action) {
    TelegramChatListAction.archive => l10n.archiveChat,
    TelegramChatListAction.unarchive => l10n.unarchiveChat,
    TelegramChatListAction.pin => l10n.pinChat,
    TelegramChatListAction.unpin => l10n.unpinChat,
    TelegramChatListAction.markUnread => l10n.markChatUnread,
    TelegramChatListAction.markRead => l10n.markChatRead,
    TelegramChatListAction.mute => l10n.muteChat,
    TelegramChatListAction.unmute => l10n.unmuteChat,
    TelegramChatListAction.clearHistory => l10n.clearChatHistory,
    TelegramChatListAction.leave => l10n.leaveChat,
    TelegramChatListAction.join => l10n.joinChat,
  };

  static IconData _chatActionIcon(TelegramChatListAction action) =>
      switch (action) {
        TelegramChatListAction.archive => Icons.archive_outlined,
        TelegramChatListAction.unarchive => Icons.unarchive_outlined,
        TelegramChatListAction.pin => Icons.push_pin_outlined,
        TelegramChatListAction.unpin => Icons.push_pin,
        TelegramChatListAction.markUnread => Icons.mark_email_unread_outlined,
        TelegramChatListAction.markRead => Icons.drafts_outlined,
        TelegramChatListAction.mute => Icons.notifications_off_outlined,
        TelegramChatListAction.unmute => Icons.notifications_active_outlined,
        TelegramChatListAction.clearHistory => Icons.delete_sweep_outlined,
        TelegramChatListAction.leave => Icons.exit_to_app_outlined,
        TelegramChatListAction.join => Icons.group_add_outlined,
      };

  static String _initials(String title) {
    final normalized = title.trim();
    if (normalized.isEmpty) return '?';
    return normalized.characters.first.toUpperCase();
  }

  static Widget _chatAvatar(TelegramChatSummary summary) {
    if (summary.isSavedMessages) {
      return const CircleAvatar(child: Icon(Icons.bookmark));
    }
    final path = summary.avatarLocalPath;
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(backgroundImage: FileImage(File(path)));
    }
    return CircleAvatar(
      child: summary.kind == TelegramChatKind.privateChat
          ? Text(_initials(summary.title))
          : Icon(_chatIcon(summary.kind)),
    );
  }

  static IconData _chatIcon(TelegramChatKind kind) => switch (kind) {
    TelegramChatKind.privateChat => Icons.person_outline,
    TelegramChatKind.secretChat => Icons.lock_outline,
    TelegramChatKind.basicGroup => Icons.group_outlined,
    TelegramChatKind.supergroup => Icons.groups_outlined,
    TelegramChatKind.channel => Icons.campaign_outlined,
  };

  static String _messagePreview(
    LocalMessageState message,
    AppLocalizations l10n,
  ) {
    if (message.originalText.isNotEmpty) return message.originalText;
    final media = message.media;
    if (media == null) return '';
    return switch (media.kind) {
      TelegramMediaKind.photo => l10n.mediaPhoto,
      TelegramMediaKind.video => l10n.mediaVideo,
      TelegramMediaKind.document => l10n.mediaFile,
      TelegramMediaKind.audio => l10n.mediaAudio,
      TelegramMediaKind.voiceNote => l10n.mediaVoiceMessage,
      TelegramMediaKind.animation => l10n.mediaAnimation,
      TelegramMediaKind.sticker => 'Sticker',
      TelegramMediaKind.contact => 'Contact',
      TelegramMediaKind.location => 'Location',
    };
  }

  static String _threadPreview(
    ChatThreadPresentation thread,
    AppLocalizations l10n,
  ) {
    final summary = thread.summary;
    if (summary.draftText case final draft? when draft.trim().isNotEmpty) {
      return 'Draft: ${draft.trim()}';
    }
    if (thread.messages.isNotEmpty &&
        (summary.lastMessageId == null ||
            thread.messages.last.identity.messageId == summary.lastMessageId)) {
      return _messagePreview(thread.messages.last, l10n);
    }
    if (summary.lastMessageText?.isNotEmpty ?? false) {
      return summary.lastMessageText!;
    }
    if (summary.lastMessageUnsupported) return l10n.unsupportedTelegramContent;
    return switch (summary.lastMessageMediaKind) {
      TelegramMediaKind.photo => l10n.mediaPhoto,
      TelegramMediaKind.video => l10n.mediaVideo,
      TelegramMediaKind.document => l10n.mediaFile,
      TelegramMediaKind.audio => l10n.mediaAudio,
      TelegramMediaKind.voiceNote => l10n.mediaVoiceMessage,
      TelegramMediaKind.animation => l10n.mediaAnimation,
      TelegramMediaKind.sticker => 'Sticker',
      TelegramMediaKind.contact => 'Contact',
      TelegramMediaKind.location => 'Location',
      null => l10n.noMessages,
    };
  }
}

final class _ChatListRow extends StatefulWidget {
  const _ChatListRow({
    super.key,
    required this.child,
    required this.selected,
    required this.onSecondaryTapDown,
  });

  final Widget child;
  final bool selected;
  final GestureTapDownCallback onSecondaryTapDown;

  @override
  State<_ChatListRow> createState() => _ChatListRowState();
}

final class _ChatListRowState extends State<_ChatListRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = widget.selected
        ? colors.primaryContainer
        : _hovered
        ? colors.surfaceContainerHighest
        : colors.surface;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onSecondaryTapDown: widget.onSecondaryTapDown,
        child: AnimatedContainer(
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Material(color: Colors.transparent, child: widget.child),
          ),
        ),
      ),
    );
  }
}

enum _ChatContextAction { open, copyName, addToFolder, removeFromFolder }

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.account, required this.subscription});

  final TelegramAccount account;
  final SubscriptionOverview? subscription;

  @override
  Widget build(BuildContext context) {
    final l10n = appLocalizationsOf(context);
    final active = subscription?.active;
    final trial = subscription?.trial;
    final isPaidWaiting =
        active == null &&
        (subscription?.paidWaitingCapacity.isNotEmpty ?? false);
    return Semantics(
      container: true,
      label: 'Akun Telegram dan status subscription',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                account.displayName,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Chip(
              avatar: Icon(
                active != null
                    ? Icons.verified_outlined
                    : isPaidWaiting
                    ? Icons.hourglass_top_outlined
                    : trial?.status == 'active' || trial?.status == 'eligible'
                    ? Icons.card_giftcard_outlined
                    : Icons.lock_clock_outlined,
                size: 18,
              ),
              label: Text(
                active != null
                    ? active.planCode
                    : isPaidWaiting
                    ? l10n.paymentWaitingCapacity
                    : trial?.status == 'active'
                    ? l10n.freeTrialLabel
                    : trial?.status == 'eligible'
                    ? l10n.freeTrialAvailable
                    : appLocalizationsOf(context).aiInactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
