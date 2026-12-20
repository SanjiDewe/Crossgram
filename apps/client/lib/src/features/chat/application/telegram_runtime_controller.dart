// The private fields intentionally receive public dependency names at the
// boundary so callers cannot access controller internals.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_chat_history_port.dart';
import '../../../telegram/application/telegram_chat_pinned_message_port.dart';
import '../../../telegram/application/telegram_chat_actions_port.dart';
import '../../../telegram/application/telegram_chat_list_pagination_port.dart';
import '../../../telegram/application/telegram_chat_folder_port.dart';
import '../../../telegram/application/telegram_chat_search_port.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/application/telegram_message_view_port.dart';
import '../../../telegram/application/telegram_public_chat_search_port.dart';
import '../../../telegram/application/telegram_poll_port.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../../payment/infrastructure/backend_payment_api.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../../translation/application/incoming_translation_controller.dart';
import '../../translation/application/translation_preferences.dart';
import 'chat_history_state.dart';
import '../domain/chat_id.dart';
import '../presentation/chat_list_screen.dart';
import 'chat_message_reducer.dart';

typedef SubscriptionOverviewLoader = Future<SubscriptionOverview> Function();
typedef PaymentHistoryLoader = Future<PaymentHistory> Function();
typedef BackendSessionAvailabilityLoader = Future<bool> Function();

/// Owns the live projection consumed by the chat list.
///
/// TDLib remains the source of message/account truth. This controller only
/// reduces updates into an in-memory UI projection and never persists message
/// content.
final class TelegramRuntimeController extends ChangeNotifier {
  TelegramRuntimeController({
    required TelegramClientPort telegramClient,
    required IncomingTranslationController incomingTranslation,
    required ChatMessageReducer messages,
    required TranslationPreferences preferences,
    SubscriptionOverviewLoader? subscriptionLoader,
    PaymentHistoryLoader? paymentHistoryLoader,
    BackendSessionAvailabilityLoader? backendSessionAvailabilityLoader,
  }) : _telegramClient = telegramClient,
       _incomingTranslation = incomingTranslation,
       _messages = messages,
       _preferences = preferences,
       _subscriptionLoader = subscriptionLoader,
       _paymentHistoryLoader = paymentHistoryLoader,
       _backendSessionAvailabilityLoader = backendSessionAvailabilityLoader;

  final TelegramClientPort _telegramClient;
  final IncomingTranslationController _incomingTranslation;
  final TranslationPreferences _preferences;
  final SubscriptionOverviewLoader? _subscriptionLoader;
  final PaymentHistoryLoader? _paymentHistoryLoader;
  final BackendSessionAvailabilityLoader? _backendSessionAvailabilityLoader;
  final ChatMessageReducer _messages;
  final _threads = <ChatId, ChatThreadPresentation>{};
  final _threadLoads = <ChatId>{};
  final _historyLoads = <ChatId>{};
  final _historyStates = <ChatId, ChatHistoryState>{};
  final _historyRetryTimers = <ChatId, Timer>{};
  final _historyRetryAttempts = <ChatId, int>{};
  StreamSubscription<TelegramUpdate>? _updatesSubscription;

  TelegramConnectionState _connectionState = TelegramConnectionState.closed;
  TelegramAccount? _account;
  SubscriptionOverview? _subscription;
  PaymentHistory? _paymentHistory;
  bool _started = false;
  bool _disposed = false;
  Future<void>? _hydrateFuture;
  bool _loadingMoreChats = false;
  bool _initialChatsLoading = false;
  bool _initialChatsFailed = false;
  List<ChatThreadPresentation> _chatSearchResults = const [];
  bool _chatSearchLoading = false;
  bool _chatSearchFailed = false;
  int _chatSearchGeneration = 0;
  String _searchQuery = '';
  TelegramMessageSearchFilter _searchFilter = TelegramMessageSearchFilter.all;
  TelegramMessageSearchChatType _searchChatType =
      TelegramMessageSearchChatType.all;
  DateTime? _searchFromDate;
  DateTime? _searchToDate;
  int? _searchSenderUserId;
  String _searchMainOffset = '';
  String _searchArchiveOffset = '';
  bool _hasMoreSearchResults = false;
  bool _loadingMoreSearchResults = false;
  final _chatFolders = <int, TelegramChatFolder>{};
  final _folderThreads = <int, List<ChatThreadPresentation>>{};
  final _folderHasMore = <int, bool>{};
  final _folderQueryLimits = <int, int>{};
  final _chatActivities = <ChatId, TelegramChatActivityKind>{};
  int? _loadingFolderId;

  ChatListPresentationState get presentationState {
    final ordered = _threads.values
        .where((thread) => thread.summary.isInChatList)
        .toList();
    ordered.sort((left, right) {
      final leftOrder = left.summary.listOrder != 0
          ? left.summary.listOrder
          : left.summary.lastActivityUnixMilliseconds;
      final rightOrder = right.summary.listOrder != 0
          ? right.summary.listOrder
          : right.summary.lastActivityUnixMilliseconds;
      final byOrder = rightOrder.compareTo(leftOrder);
      return byOrder != 0
          ? byOrder
          : right.summary.chatId.value.compareTo(left.summary.chatId.value);
    });
    return ChatListPresentationState(
      connectionState: _connectionState,
      account: _account,
      threads: List<ChatThreadPresentation>.unmodifiable(ordered),
      searchResults: _chatSearchResults,
      isSearchingChats: _chatSearchLoading,
      chatSearchFailed: _chatSearchFailed,
      hasMoreSearchResults: _hasMoreSearchResults,
      loadingMoreSearchResults: _loadingMoreSearchResults,
      subscription: _subscription,
      paymentHistory: _paymentHistory,
      hasMoreChats:
          _telegramClient is TelegramChatListPaginationPort &&
          (_telegramClient as TelegramChatListPaginationPort).hasMoreChats,
      loadingMoreChats: _loadingMoreChats,
      initialChatsLoading: _initialChatsLoading,
      initialChatsFailed: _initialChatsFailed,
      chatFolders: List<TelegramChatFolder>.unmodifiable(
        _chatFolders.values.toList()..sort((a, b) => a.id.compareTo(b.id)),
      ),
      folderThreads: Map<int, List<ChatThreadPresentation>>.unmodifiable(
        _folderThreads,
      ),
      folderHasMore: Map<int, bool>.unmodifiable(_folderHasMore),
      loadingFolderId: _loadingFolderId,
    );
  }

  TelegramChatActivityKind? chatActivityFor(ChatId chatId) =>
      _chatActivities[chatId];

  Future<void> loadChatFolder(int folderId) async {
    _ensureUsable();
    final port = _telegramClient;
    if (port is! TelegramChatFolderPort || _loadingFolderId == folderId) return;
    _loadingFolderId = folderId;
    notifyListeners();
    try {
      final folderPort = port as TelegramChatFolderPort;
      final queryLimit = (_folderQueryLimits[folderId] ?? 0) + 100;
      final summaries = await folderPort.loadFolderChats(
        folderId: folderId,
        limit: 100,
      );
      _folderQueryLimits[folderId] = queryLimit;
      if (_disposed) return;
      _folderHasMore[folderId] = summaries.length >= queryLimit;
      _folderThreads[folderId] = List<ChatThreadPresentation>.unmodifiable(
        summaries.map((summary) {
          final thread = ChatThreadPresentation(
            summary: summary,
            messages: _messages.messagesFor(summary.chatId),
          );
          _threads[summary.chatId] = thread;
          return thread;
        }),
      );
    } finally {
      if (_loadingFolderId == folderId) _loadingFolderId = null;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> createChatFolder(String name) async {
    _ensureUsable();
    final port = _telegramClient;
    if (port is! TelegramChatFolderPort) {
      throw StateError('Telegram folders are unavailable');
    }
    await (port as TelegramChatFolderPort).createFolder(name);
  }

  Future<void> deleteChatFolder(int folderId) async {
    _ensureUsable();
    final port = _telegramClient;
    if (port is! TelegramChatFolderPort) {
      throw StateError('Telegram folders are unavailable');
    }
    await (port as TelegramChatFolderPort).deleteFolder(folderId);
    _folderQueryLimits.remove(folderId);
    _folderHasMore.remove(folderId);
    _folderThreads.remove(folderId);
  }

  Future<void> addChatToFolder({
    required ChatId chatId,
    required int folderId,
  }) async {
    _ensureUsable();
    final port = _telegramClient;
    if (port is! TelegramChatFolderPort) {
      throw StateError('Telegram folders are unavailable');
    }
    await (port as TelegramChatFolderPort).addChatToFolder(
      chatId: chatId,
      folderId: folderId,
    );
    await loadChatFolder(folderId);
  }

  Future<void> removeChatFromFolder({
    required ChatId chatId,
    required int folderId,
  }) async {
    _ensureUsable();
    final port = _telegramClient;
    if (port is! TelegramChatFolderPort) {
      throw StateError('Telegram folders are unavailable');
    }
    await (port as TelegramChatFolderPort).removeChatFromFolder(
      chatId: chatId,
      folderId: folderId,
    );
    _folderQueryLimits[folderId] = 0;
    await loadChatFolder(folderId);
  }

  Future<void> loadMoreChats() async {
    _ensureUsable();
    if (_loadingMoreChats ||
        _telegramClient is! TelegramChatListPaginationPort ||
        !(_telegramClient as TelegramChatListPaginationPort).hasMoreChats) {
      return;
    }
    _loadingMoreChats = true;
    notifyListeners();
    try {
      final summaries = await _telegramClient.loadChats(limit: 100);
      if (_disposed) return;
      for (final summary in summaries) {
        _threads.putIfAbsent(
          summary.chatId,
          () => ChatThreadPresentation(
            summary: summary,
            messages: _messages.messagesFor(summary.chatId),
          ),
        );
      }
    } finally {
      _loadingMoreChats = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> searchChats(
    String query, {
    TelegramMessageSearchFilter? filter,
    TelegramMessageSearchChatType? chatType,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    _ensureUsable();
    final generation = ++_chatSearchGeneration;
    final normalized = query.trim();
    _searchQuery = normalized;
    final effectiveFilter = filter ?? _searchFilter;
    _searchFilter = effectiveFilter;
    final effectiveChatType = chatType ?? _searchChatType;
    _searchChatType = effectiveChatType;
    if (fromDate != null || toDate != null) {
      _searchFromDate = fromDate;
      _searchToDate = toDate;
    }
    _searchMainOffset = '';
    _searchArchiveOffset = '';
    _hasMoreSearchResults = false;
    _loadingMoreSearchResults = false;
    if (normalized.isEmpty) {
      _chatSearchResults = const [];
      _chatSearchLoading = false;
      _chatSearchFailed = false;
      notifyListeners();
      return;
    }
    final search = _telegramClient is TelegramChatSearchPort
        ? _telegramClient as TelegramChatSearchPort
        : null;
    if (search == null) {
      _chatSearchResults = const [];
      _chatSearchLoading = false;
      _chatSearchFailed = true;
      notifyListeners();
      return;
    }
    _chatSearchLoading = true;
    _chatSearchFailed = false;
    _chatSearchResults = const [];
    notifyListeners();
    try {
      final results = await search.searchChats(normalized);
      if (_disposed || generation != _chatSearchGeneration) return;
      final searchResults = <ChatThreadPresentation>[
        for (final summary in results)
          ChatThreadPresentation(
            summary: summary,
            messages: _messages.messagesFor(summary.chatId),
            searchResultKind: ChatSearchResultKind.chats,
          ),
      ];
      final publicSearch = _telegramClient is TelegramPublicChatSearchPort
          ? _telegramClient as TelegramPublicChatSearchPort
          : null;
      if (publicSearch != null) {
        final publicChats = await publicSearch.searchPublicChats(normalized);
        if (_disposed || generation != _chatSearchGeneration) return;
        final knownChatIds = searchResults
            .map((thread) => thread.summary.chatId)
            .toSet();
        for (final summary in publicChats) {
          if (!knownChatIds.add(summary.chatId)) continue;
          searchResults.add(
            ChatThreadPresentation(
              summary: summary,
              messages: _messages.messagesFor(summary.chatId),
              searchResultKind: ChatSearchResultKind.chats,
            ),
          );
        }
      }
      final expanded = _telegramClient is TelegramExpandedSearchPort
          ? _telegramClient as TelegramExpandedSearchPort
          : null;
      if (expanded != null) {
        final contacts = await expanded.searchContacts(normalized);
        if (_disposed || generation != _chatSearchGeneration) return;
        for (final summary in contacts) {
          searchResults.add(
            ChatThreadPresentation(
              summary: summary,
              messages: _messages.messagesFor(summary.chatId),
              searchResultKind: ChatSearchResultKind.contacts,
            ),
          );
        }
        final pagePort = _telegramClient is TelegramMessageSearchPaginationPort
            ? _telegramClient as TelegramMessageSearchPaginationPort
            : null;
        final page = pagePort == null
            ? null
            : await pagePort.searchMessagesPage(
                normalized,
                filter: effectiveFilter,
                chatType: effectiveChatType,
                fromDate: _searchFromDate,
                toDate: _searchToDate,
                senderUserId: _searchSenderUserId,
              );
        _searchMainOffset = page?.mainOffset ?? '';
        _searchArchiveOffset = page?.archiveOffset ?? '';
        _hasMoreSearchResults = page?.hasMore ?? false;
        final messages =
            page?.results ??
            await expanded.searchMessages(
              normalized,
              filter: effectiveFilter,
              chatType: effectiveChatType,
              fromDate: _searchFromDate,
              toDate: _searchToDate,
              senderUserId: _searchSenderUserId,
            );
        if (_disposed || generation != _chatSearchGeneration) return;
        for (final result in messages) {
          _messages.applyHistory(result.message);
          searchResults.add(
            ChatThreadPresentation(
              summary: result.chat,
              messages: _messages.messagesFor(result.chat.chatId),
              searchResultKind: ChatSearchResultKind.messages,
              searchResultMessageId: result.message.messageId,
            ),
          );
        }
      }
      _chatSearchResults = List<ChatThreadPresentation>.unmodifiable(
        searchResults,
      );
    } on Object catch (error) {
      if (_disposed || generation != _chatSearchGeneration) return;
      developer.log(
        'Telegram chat search failed (${error.runtimeType})',
        name: 'sanovabase.telegram',
      );
      _chatSearchResults = const [];
      _chatSearchFailed = true;
    } finally {
      if (!_disposed && generation == _chatSearchGeneration) {
        _chatSearchLoading = false;
        notifyListeners();
      }
    }
  }

  void setSearchFilter(TelegramMessageSearchFilter filter) {
    _searchFilter = filter;
    if (_searchQuery.trim().isNotEmpty) {
      unawaited(searchChats(_searchQuery, filter: filter));
    }
  }

  void setSearchChatType(TelegramMessageSearchChatType chatType) {
    _searchChatType = chatType;
    if (_searchQuery.trim().isNotEmpty) {
      unawaited(searchChats(_searchQuery, chatType: chatType));
    }
  }

  void setSearchDateRange(DateTimeRange? range) {
    _searchFromDate = range?.start;
    _searchToDate = range?.end;
    if (_searchQuery.trim().isNotEmpty) {
      unawaited(searchChats(_searchQuery));
    }
  }

  void setSearchSenderUserId(int? userId) {
    _searchSenderUserId = userId;
    if (_searchQuery.trim().isNotEmpty) {
      unawaited(searchChats(_searchQuery));
    }
  }

  Future<void> loadMoreSearchResults() async {
    if (_loadingMoreSearchResults || !_hasMoreSearchResults) return;
    final port = _telegramClient is TelegramMessageSearchPaginationPort
        ? _telegramClient as TelegramMessageSearchPaginationPort
        : null;
    if (port == null || _searchQuery.isEmpty) return;
    final generation = _chatSearchGeneration;
    _loadingMoreSearchResults = true;
    notifyListeners();
    try {
      final page = await port.searchMessagesPage(
        _searchQuery,
        mainOffset: _searchMainOffset,
        archiveOffset: _searchArchiveOffset,
        filter: _searchFilter,
        chatType: _searchChatType,
        fromDate: _searchFromDate,
        toDate: _searchToDate,
        senderUserId: _searchSenderUserId,
      );
      if (_disposed || generation != _chatSearchGeneration) return;
      final additions = <ChatThreadPresentation>[];
      for (final result in page.results) {
        _messages.applyHistory(result.message);
        additions.add(
          ChatThreadPresentation(
            summary: result.chat,
            messages: _messages.messagesFor(result.chat.chatId),
            searchResultKind: ChatSearchResultKind.messages,
            searchResultMessageId: result.message.messageId,
          ),
        );
      }
      _chatSearchResults = List.unmodifiable([
        ..._chatSearchResults,
        ...additions,
      ]);
      _searchMainOffset = page.mainOffset;
      _searchArchiveOffset = page.archiveOffset;
      _hasMoreSearchResults = page.hasMore;
    } finally {
      if (!_disposed && generation == _chatSearchGeneration) {
        _loadingMoreSearchResults = false;
        notifyListeners();
      }
    }
  }

  Future<void> setChatArchived({
    required ChatId chatId,
    required bool archived,
  }) => _runChatAction(
    chatId,
    (actions) => actions.setArchived(chatId: chatId, archived: archived),
  );

  Future<void> setChatPinned({required ChatId chatId, required bool pinned}) =>
      _runChatAction(
        chatId,
        (actions) => actions.setPinned(chatId: chatId, pinned: pinned),
      );

  Future<void> setChatMarkedUnread({
    required ChatId chatId,
    required bool unread,
  }) => _runChatAction(
    chatId,
    (actions) => actions.setMarkedUnread(chatId: chatId, unread: unread),
  );

  Future<void> setChatMuted({required ChatId chatId, required bool muted}) =>
      _runChatAction(
        chatId,
        (actions) => actions.setMuted(chatId: chatId, muted: muted),
      );

  Future<void> clearChatHistory({required ChatId chatId}) async {
    await _runChatAction(
      chatId,
      (actions) => actions.clearHistory(chatId: chatId),
    );
    if (_disposed) return;
    _messages.clearChat(chatId);
    _historyStates[chatId] = const ChatHistoryState(
      phase: ChatHistoryPhase.loaded,
    );
    _refreshThreadMessages(chatId);
    notifyListeners();
  }

  Future<void> _runChatAction(
    ChatId chatId,
    Future<void> Function(TelegramChatActionsPort actions) action,
  ) async {
    _ensureUsable();
    final client = _telegramClient;
    if (client is! TelegramChatActionsPort) {
      throw StateError('Telegram chat actions are unavailable');
    }
    await action(client as TelegramChatActionsPort);
  }

  void retryInitialChatLoad() {
    _ensureUsable();
    if (_initialChatsLoading) return;
    _initialChatsFailed = false;
    unawaited(_hydrate());
  }

  TranslationPreferences get preferences => _preferences;

  ChatHistoryState historyStateFor(ChatId chatId) =>
      _historyStates[chatId] ?? const ChatHistoryState.notStarted();

  Future<void> start(TelegramClientConfiguration configuration) async {
    _ensureUsable();
    if (_started) {
      return;
    }
    final subscription = _telegramClient.updates.listen(_onUpdate);
    _updatesSubscription = subscription;
    try {
      await _telegramClient.start(configuration);
    } on Object {
      await subscription.cancel();
      if (identical(_updatesSubscription, subscription)) {
        _updatesSubscription = null;
      }
      rethrow;
    }
    _started = true;
    _connectionState = TelegramConnectionState.connecting;
    notifyListeners();
  }

  Future<void> refreshSubscription() async {
    final loader = _subscriptionLoader;
    if (loader == null) {
      return;
    }
    _subscription = await loader();
    notifyListeners();
  }

  Future<void> refreshPaymentHistory() async {
    final loader = _paymentHistoryLoader;
    if (loader == null) {
      return;
    }
    _paymentHistory = await loader();
    notifyListeners();
  }

  /// Refreshes independent backend projections without discarding a successful
  /// result when the other endpoint is temporarily unavailable.
  Future<void> refreshBackendMetadata() async {
    final sessionAvailable = _backendSessionAvailabilityLoader;
    if (sessionAvailable != null && !await sessionAvailable()) {
      return;
    }
    Object? firstError;
    try {
      await refreshSubscription();
    } on Object catch (error) {
      firstError = error;
    }
    try {
      await refreshPaymentHistory();
    } on Object catch (error) {
      firstError ??= error;
    }
    if (firstError != null) {
      Error.throwWithStackTrace(firstError, StackTrace.current);
    }
  }

  Future<void> close() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    for (final timer in _historyRetryTimers.values) {
      timer.cancel();
    }
    _historyRetryTimers.clear();
    _historyRetryAttempts.clear();
    await _updatesSubscription?.cancel();
    await _telegramClient.close();
    _connectionState = TelegramConnectionState.closed;
    notifyListeners();
  }

  ChatMessageReducer reducerFor(ChatId chatId) => _messages;

  Future<void> translateMessage({
    required ChatId chatId,
    required int messageId,
    String? targetLanguage,
  }) async {
    _ensureUsable();
    await _incomingTranslation.translateManually(
      chatId: chatId,
      messageId: messageId,
      targetLanguage: targetLanguage,
    );
    _refreshThreadMessages(chatId);
    notifyListeners();
  }

  Future<String> translateMessagePreview({
    required ChatId chatId,
    required int messageId,
    required String targetLanguage,
  }) {
    _ensureUsable();
    return _incomingTranslation.translatePreview(
      chatId: chatId,
      messageId: messageId,
      targetLanguage: targetLanguage,
    );
  }

  Future<void> cancelMessageTranslation({
    required ChatId chatId,
    required int messageId,
  }) async {
    _ensureUsable();
    await _incomingTranslation.cancel(chatId: chatId, messageId: messageId);
    _refreshThreadMessages(chatId);
    notifyListeners();
  }

  Future<void> loadChatHistory(ChatId chatId, {int limit = 100}) async {
    _ensureUsable();
    final history = _telegramClient is TelegramChatHistoryPort
        ? _telegramClient as TelegramChatHistoryPort
        : null;
    final current = historyStateFor(chatId);
    if (current.phase == ChatHistoryPhase.loading ||
        !_historyLoads.add(chatId)) {
      return;
    }
    if (current.phase == ChatHistoryPhase.loaded) {
      _historyLoads.remove(chatId);
      _historyRetryTimers.remove(chatId)?.cancel();
      _historyRetryAttempts.remove(chatId);
      unawaited(_markIncomingMessagesViewed(chatId));
      return;
    }
    _historyStates[chatId] = const ChatHistoryState.loading();
    notifyListeners();
    try {
      if (history == null) {
        throw StateError('Telegram history is unavailable');
      }
      var fromMessageId = 0;
      while (true) {
        final messages = await history
            .loadHistory(
              chatId: chatId,
              limit: limit,
              fromMessageId: fromMessageId,
            )
            .timeout(const Duration(seconds: 20));
        if (_disposed) return;
        if (messages.isEmpty) break;

        _applyHistoryPage(chatId, messages);
        _refreshThreadMessages(chatId);
        notifyListeners();

        final oldest = _oldestMessageId(chatId);
        if (oldest == null || (fromMessageId != 0 && oldest >= fromMessageId)) {
          break;
        }
        // A short page is TDLib's end-of-history signal. An exact page is
        // followed by one empty request to distinguish a full final page.
        if (messages.length < limit) break;
        fromMessageId = oldest;
      }

      if (_telegramClient is TelegramChatPinnedMessagePort) {
        // The pinned banner is supplementary. A chat with no pinned message
        // must still reach the loaded/empty state when this optional request
        // is unsupported or temporarily rejected by TDLib.
        try {
          final pinned =
              await (_telegramClient as TelegramChatPinnedMessagePort)
                  .loadPinnedMessage(chatId: chatId)
                  .timeout(const Duration(seconds: 3));
          if (pinned != null) {
            _applyHistoryPage(chatId, [pinned]);
            _refreshThreadMessages(chatId);
            notifyListeners();
          }
        } on Object {
          // Keep the authoritative history result; omit only the banner.
        }
      }

      _historyStates[chatId] = const ChatHistoryState(
        phase: ChatHistoryPhase.loaded,
      );
      _historyRetryTimers.remove(chatId)?.cancel();
      _historyRetryAttempts.remove(chatId);
      notifyListeners();
      unawaited(_markIncomingMessagesViewed(chatId));
    } on Object {
      if (!_disposed) {
        _historyStates[chatId] = const ChatHistoryState.failed();
        _scheduleHistoryRetry(chatId, limit);
        notifyListeners();
      }
    } finally {
      _historyLoads.remove(chatId);
    }
  }

  void _scheduleHistoryRetry(ChatId chatId, int limit) {
    _historyRetryTimers.remove(chatId)?.cancel();
    final attempt = (_historyRetryAttempts[chatId] ?? 0) + 1;
    _historyRetryAttempts[chatId] = attempt;
    final delaySeconds = switch (attempt) {
      1 => 1,
      2 => 2,
      3 => 4,
      4 => 8,
      _ => 15,
    };
    _historyRetryTimers[chatId] = Timer(Duration(seconds: delaySeconds), () {
      _historyRetryTimers.remove(chatId);
      if (!_disposed) unawaited(loadChatHistory(chatId, limit: limit));
    });
  }

  Future<void> _markIncomingMessagesViewed(ChatId chatId) async {
    final viewPort = _telegramClient is TelegramMessageViewPort
        ? _telegramClient as TelegramMessageViewPort
        : null;
    if (viewPort == null) return;
    final messageIds = _messages
        .messagesFor(chatId)
        .where((message) => !message.isOutgoing)
        .map((message) => message.identity.messageId)
        .where((messageId) => messageId > 0)
        .toList(growable: false);
    if (messageIds.isEmpty) return;
    try {
      await viewPort.viewMessages(chatId: chatId, messageIds: messageIds);
    } on Object {
      // Message history remains usable when Telegram read acknowledgement fails.
    }
  }

  void _applyHistoryPage(ChatId chatId, List<TelegramMessageUpdate> messages) {
    for (final message in messages) {
      if (message.chatId != chatId ||
          message.delivery != TelegramUpdateDelivery.synchronized) {
        throw StateError('history adapter returned an invalid message');
      }
      _messages.applyHistory(message);
    }
  }

  int? _oldestMessageId(ChatId chatId) {
    final ids = _messages
        .messagesFor(chatId)
        .map((message) => message.identity.messageId)
        .where((id) => id > 0);
    if (ids.isEmpty) return null;
    return ids.reduce((left, right) => left < right ? left : right);
  }

  Future<void> downloadMedia(int fileId) async {
    _ensureUsable();
    final media = _telegramClient;
    if (media is! TelegramMediaPort) {
      throw StateError('Telegram media download is unavailable');
    }
    await (media as TelegramMediaPort).downloadFile(fileId);
  }

  Future<void> cancelMediaDownload(int fileId) async {
    _ensureUsable();
    final media = _telegramClient;
    if (media is! TelegramMediaPort) {
      throw StateError('Telegram media downloads are unavailable');
    }
    await (media as TelegramMediaPort).cancelDownloadFile(fileId);
  }

  Future<void> _hydrate() {
    return _hydrateFuture ??= _hydrateOnce().whenComplete(() {
      _hydrateFuture = null;
    });
  }

  Future<void> _hydrateOnce() async {
    if (_disposed) return;
    var stage = 'getMe';
    _loadingMoreChats = true;
    _initialChatsLoading = true;
    _initialChatsFailed = false;
    notifyListeners();
    try {
      _account = await _telegramClient.getMe();
      if (_disposed) return;
      // Show the connected shell before the full chat snapshot is fetched.
      // TDLib can then publish chat summaries progressively while the initial
      // list is being hydrated.
      notifyListeners();
      stage = 'loadChats';
      final summaries = await _telegramClient.loadChats(limit: 100);
      if (_disposed) return;
      for (final summary in summaries) {
        _threads.putIfAbsent(
          summary.chatId,
          () => ChatThreadPresentation(
            summary: summary,
            messages: _messages.messagesFor(summary.chatId),
          ),
        );
      }
      // TDLib state remains useful before backend login and during backend
      // outages, so publish it before loading optional account metadata.
      notifyListeners();
      try {
        await refreshBackendMetadata();
      } on Object {
        // Backend authentication can be completed from the connected shell.
        // A backend failure must not hide locally available Telegram chats.
      }
    } on Object catch (error) {
      _initialChatsFailed = true;
      developer.log(
        'Telegram account/chat hydration failed during $stage (${error.runtimeType})',
        name: 'sanovabase.telegram',
      );
      // Connection state remains authoritative; a later ready event can retry.
    } finally {
      _loadingMoreChats = false;
      _initialChatsLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _onUpdate(TelegramUpdate update) {
    if (update is TelegramChatFoldersUpdate) {
      _chatFolders
        ..clear()
        ..addEntries(
          update.folders.map((folder) => MapEntry(folder.id, folder)),
        );
      _folderThreads.removeWhere(
        (folderId, _) => !_chatFolders.containsKey(folderId),
      );
      _folderHasMore.removeWhere(
        (folderId, _) => !_chatFolders.containsKey(folderId),
      );
      _folderQueryLimits.removeWhere(
        (folderId, _) => !_chatFolders.containsKey(folderId),
      );
      notifyListeners();
      return;
    }
    if (update is TelegramChatSummaryUpdate) {
      final summary = update.summary;
      _threads[summary.chatId] = ChatThreadPresentation(
        summary: summary,
        messages: _messages.messagesFor(summary.chatId),
      );
      for (final entry in _folderThreads.entries.toList(growable: false)) {
        final index = entry.value.indexWhere(
          (thread) => thread.summary.chatId == summary.chatId,
        );
        if (index < 0) continue;
        final updated = entry.value.toList(growable: false);
        updated[index] = _threads[summary.chatId]!;
        _folderThreads[entry.key] = List<ChatThreadPresentation>.unmodifiable(
          updated,
        );
      }
      notifyListeners();
      return;
    }
    if (update is TelegramIncomingReadUpdate) {
      _messages.markIncomingRead(update);
      final thread = _threads[update.chatId];
      if (thread != null) {
        _threads[update.chatId] = ChatThreadPresentation(
          summary: thread.summary.copyWith(unreadCount: update.unreadCount),
          messages: _messages.messagesFor(update.chatId),
        );
      }
      notifyListeners();
      return;
    }
    if (update is TelegramLocalFileUpdate) {
      _messages.applyLocalFileUpdate(update);
      for (final entry in _threads.entries.toList(growable: false)) {
        final thread = entry.value;
        final summary = thread.summary;
        _threads[entry.key] = ChatThreadPresentation(
          summary:
              summary.avatarFileId == update.fileId &&
                  update.isDownloadingCompleted &&
                  update.localPath.isNotEmpty
              ? summary.copyWith(avatarLocalPath: update.localPath)
              : summary,
          messages: _messages.messagesFor(entry.key),
        );
      }
      notifyListeners();
      return;
    }
    if (update is TelegramConnectionUpdate) {
      _connectionState = update.state;
      notifyListeners();
      if (update.state == TelegramConnectionState.ready) {
        unawaited(_hydrate());
      }
      return;
    }
    if (update is TelegramChatActivityUpdate) {
      final activity = update.activity;
      if (activity == null) {
        _chatActivities.remove(update.chatId);
      } else {
        _chatActivities[update.chatId] = activity;
      }
      notifyListeners();
      return;
    }
    if (update is TelegramMessageUpdate) {
      _messages.apply(update);
      if (_threads.containsKey(update.chatId)) {
        _refreshThreadMessages(update.chatId);
      } else {
        unawaited(_loadMissingThread(update.chatId));
      }
      notifyListeners();
      unawaited(_translateAndNotify(update));
      return;
    }
    if (update is TelegramMessageReactionsUpdate) {
      if (_messages.applyReactions(update)) {
        _refreshThreadMessages(update.chatId);
        notifyListeners();
      }
      return;
    }
    if (update is TelegramPollUpdate) {
      if (_messages.applyPoll(update)) {
        for (final thread in _threads.values.toList(growable: false)) {
          if (_messages
              .messagesFor(thread.summary.chatId)
              .any((message) => message.poll?.id == update.poll.id)) {
            _refreshThreadMessages(thread.summary.chatId);
          }
        }
        notifyListeners();
      }
      return;
    }
    if (update is TelegramMessagePinnedUpdate) {
      if (_messages.applyPinned(update)) {
        _refreshThreadMessages(update.chatId);
        notifyListeners();
      }
      return;
    }
    if (update is TelegramSenderNameUpdate) {
      final affectedChats = _messages.resolveSenderName(update);
      for (final chatId in affectedChats) {
        _refreshThreadMessages(chatId);
      }
      if (affectedChats.isNotEmpty) notifyListeners();
      return;
    }
    if (update is TelegramMessagesDeletedUpdate) {
      _messages.removeAll(update);
      _refreshThreadMessages(update.chatId);
      notifyListeners();
      return;
    }
    if (update is TelegramMessageIdentityChangedUpdate) {
      _messages.replaceIdentity(update);
      _refreshThreadMessages(update.chatId);
      notifyListeners();
      return;
    }
    if (update is TelegramMessageStatusUpdate) {
      _messages.applyStatus(update);
      _refreshThreadMessages(update.chatId);
      notifyListeners();
      return;
    }
    if (update is TelegramOutgoingReadUpdate) {
      _messages.markOutgoingRead(update);
      _refreshThreadMessages(update.chatId);
      notifyListeners();
    }
  }

  Future<void> setPollAnswer({
    required ChatId chatId,
    required int messageId,
    required List<int> optionIds,
  }) async {
    _ensureUsable();
    final port = _telegramClient is TelegramPollPort
        ? _telegramClient as TelegramPollPort
        : null;
    if (port == null) throw StateError('Telegram polls are unavailable');
    await port.setPollAnswer(
      chatId: chatId,
      messageId: messageId,
      optionIds: optionIds,
    );
  }

  Future<void> _loadMissingThread(ChatId chatId) async {
    if (!_threadLoads.add(chatId)) return;
    try {
      final summaries = await _telegramClient.loadChats(limit: 100);
      for (final summary in summaries) {
        if (summary.chatId != chatId) continue;
        _threads[chatId] = ChatThreadPresentation(
          summary: summary,
          messages: _messages.messagesFor(chatId),
        );
        notifyListeners();
        return;
      }
    } on Object {
      // The message remains in the local reducer. A later live update or ready
      // hydration can retry discovery without fabricating chat metadata.
    } finally {
      _threadLoads.remove(chatId);
    }
  }

  Future<void> _translateAndNotify(TelegramMessageUpdate update) async {
    if (update.isSecretChat) return;
    await _incomingTranslation.onTelegramMessage(update);
    _refreshThreadMessages(update.chatId);
    notifyListeners();
  }

  void _refreshThreadMessages(ChatId chatId) {
    final current = _threads[chatId];
    if (current == null) {
      return;
    }
    _threads[chatId] = ChatThreadPresentation(
      summary: current.summary,
      messages: _messages.messagesFor(chatId),
    );
    for (final entry in _folderThreads.entries.toList(growable: false)) {
      final index = entry.value.indexWhere(
        (thread) => thread.summary.chatId == chatId,
      );
      if (index < 0) continue;
      final updated = entry.value.toList(growable: false);
      updated[index] = _threads[chatId]!;
      _folderThreads[entry.key] = List<ChatThreadPresentation>.unmodifiable(
        updated,
      );
    }
  }

  void _ensureUsable() {
    if (_disposed) {
      throw StateError('Telegram runtime controller is disposed');
    }
  }
}
