// The private fields intentionally receive public dependency names at the
// boundary so callers cannot access controller internals.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_chat_history_port.dart';
import '../../../telegram/application/telegram_chat_actions_port.dart';
import '../../../telegram/application/telegram_chat_list_pagination_port.dart';
import '../../../telegram/application/telegram_chat_folder_port.dart';
import '../../../telegram/application/telegram_chat_search_port.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/application/telegram_message_view_port.dart';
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
  }) : _telegramClient = telegramClient,
       _incomingTranslation = incomingTranslation,
       _messages = messages,
       _preferences = preferences,
       _subscriptionLoader = subscriptionLoader,
       _paymentHistoryLoader = paymentHistoryLoader;

  final TelegramClientPort _telegramClient;
  final IncomingTranslationController _incomingTranslation;
  final TranslationPreferences _preferences;
  final SubscriptionOverviewLoader? _subscriptionLoader;
  final PaymentHistoryLoader? _paymentHistoryLoader;
  final ChatMessageReducer _messages;
  final _threads = <ChatId, ChatThreadPresentation>{};
  final _threadLoads = <ChatId>{};
  final _historyLoads = <ChatId>{};
  final _historyStates = <ChatId, ChatHistoryState>{};
  final _oldestHistoryCursors = <ChatId, int>{};
  final _newestHistoryCursors = <ChatId, int>{};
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
  final _chatFolders = <int, TelegramChatFolder>{};
  final _folderThreads = <int, List<ChatThreadPresentation>>{};
  final _folderHasMore = <int, bool>{};
  final _folderQueryLimits = <int, int>{};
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

  Future<void> searchChats(String query) async {
    _ensureUsable();
    final generation = ++_chatSearchGeneration;
    final normalized = query.trim();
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
      final summaries = <ChatId, TelegramChatSummary>{
        for (final summary in results) summary.chatId: summary,
      };
      final expanded = _telegramClient is TelegramExpandedSearchPort
          ? _telegramClient as TelegramExpandedSearchPort
          : null;
      if (expanded != null) {
        final contacts = await expanded.searchContacts(normalized);
        if (_disposed || generation != _chatSearchGeneration) return;
        for (final summary in contacts) {
          summaries.putIfAbsent(summary.chatId, () => summary);
        }
        final messages = await expanded.searchMessages(normalized);
        if (_disposed || generation != _chatSearchGeneration) return;
        for (final result in messages) {
          _messages.applyHistory(result.message);
          summaries.putIfAbsent(result.chat.chatId, () => result.chat);
        }
      }
      _chatSearchResults = List<ChatThreadPresentation>.unmodifiable(
        summaries.values.map(
          (summary) => ChatThreadPresentation(
            summary: summary,
            messages: _messages.messagesFor(summary.chatId),
          ),
        ),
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
    _oldestHistoryCursors.remove(chatId);
    _newestHistoryCursors.remove(chatId);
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
    await _updatesSubscription?.cancel();
    await _telegramClient.close();
    _connectionState = TelegramConnectionState.closed;
    notifyListeners();
  }

  ChatMessageReducer reducerFor(ChatId chatId) => _messages;

  Future<void> translateMessage({
    required ChatId chatId,
    required int messageId,
  }) async {
    _ensureUsable();
    await _incomingTranslation.translateManually(
      chatId: chatId,
      messageId: messageId,
    );
    _refreshThreadMessages(chatId);
    notifyListeners();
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

  Future<void> loadChatHistory(
    ChatId chatId, {
    int limit = 100,
    int fromMessageId = 0,
    TelegramChatHistoryDirection direction =
        TelegramChatHistoryDirection.backward,
  }) async {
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
      unawaited(_markIncomingMessagesViewed(chatId));
      return;
    }
    _historyStates[chatId] = const ChatHistoryState.loading();
    notifyListeners();
    try {
      if (history == null) {
        throw StateError('Telegram history is unavailable');
      }
      final messages = await history.loadHistory(
        chatId: chatId,
        limit: limit,
        fromMessageId: fromMessageId,
        direction: direction,
      );
      if (_disposed) return;
      _applyHistoryPage(chatId, messages);
      final oldest = _oldestMessageId(chatId);
      final newest = _newestMessageId(chatId);
      if (oldest != null) _oldestHistoryCursors[chatId] = oldest;
      if (newest != null) _newestHistoryCursors[chatId] = newest;
      if (fromMessageId > 0 &&
          direction == TelegramChatHistoryDirection.backward) {
        _newestHistoryCursors[chatId] = fromMessageId;
      }
      _historyStates[chatId] = ChatHistoryState(
        phase: ChatHistoryPhase.loaded,
        // A non-empty page means there may be another page. The next empty
        // response, not a short page, is the authoritative end marker.
        hasOlderMessages: messages.isNotEmpty,
        hasNewerMessages:
            fromMessageId > 0 &&
            direction == TelegramChatHistoryDirection.backward &&
            messages.isNotEmpty,
      );
      _refreshThreadMessages(chatId);
      notifyListeners();
      unawaited(_markIncomingMessagesViewed(chatId));
    } on Object {
      if (!_disposed) {
        _historyStates[chatId] = const ChatHistoryState.failed();
        notifyListeners();
      }
    } finally {
      _historyLoads.remove(chatId);
    }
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

  Future<void> loadOlderChatHistory(ChatId chatId, {int limit = 100}) async {
    _ensureUsable();
    final history = _telegramClient is TelegramChatHistoryPort
        ? _telegramClient as TelegramChatHistoryPort
        : null;
    final current = historyStateFor(chatId);
    final cursor = _oldestHistoryCursors[chatId];
    if (history == null ||
        current.phase != ChatHistoryPhase.loaded ||
        !current.hasOlderMessages ||
        current.isLoadingOlder ||
        cursor == null ||
        !_historyLoads.add(chatId)) {
      return;
    }
    _historyStates[chatId] = current.copyWith(
      isLoadingOlder: true,
      olderLoadFailed: false,
    );
    notifyListeners();
    try {
      final messages = await history.loadHistory(
        chatId: chatId,
        limit: limit,
        fromMessageId: cursor,
        direction: TelegramChatHistoryDirection.backward,
      );
      if (_disposed) return;
      _applyHistoryPage(chatId, messages);
      final newOldest = _oldestMessageId(chatId);
      final madeProgress = newOldest != null && newOldest < cursor;
      if (madeProgress) _oldestHistoryCursors[chatId] = newOldest;
      _historyStates[chatId] = current.copyWith(
        hasOlderMessages: messages.isNotEmpty && madeProgress,
        isLoadingOlder: false,
      );
      _refreshThreadMessages(chatId);
      notifyListeners();
    } on Object {
      if (!_disposed) {
        _historyStates[chatId] = current.copyWith(
          isLoadingOlder: false,
          olderLoadFailed: true,
        );
        notifyListeners();
      }
    } finally {
      _historyLoads.remove(chatId);
    }
  }

  Future<void> loadNewerChatHistory(ChatId chatId, {int limit = 100}) async {
    _ensureUsable();
    final history = _telegramClient is TelegramChatHistoryPort
        ? _telegramClient as TelegramChatHistoryPort
        : null;
    final current = historyStateFor(chatId);
    final cursor = _newestHistoryCursors[chatId];
    if (history == null ||
        current.phase != ChatHistoryPhase.loaded ||
        !current.hasNewerMessages ||
        current.isLoadingNewer ||
        cursor == null ||
        !_historyLoads.add(chatId)) {
      return;
    }
    _historyStates[chatId] = current.copyWith(
      isLoadingNewer: true,
      newerLoadFailed: false,
    );
    notifyListeners();
    try {
      final messages = await history.loadHistory(
        chatId: chatId,
        limit: limit,
        fromMessageId: cursor,
        direction: TelegramChatHistoryDirection.forward,
      );
      if (_disposed) return;
      _applyHistoryPage(chatId, messages);
      final newNewest = _newestMessageId(chatId);
      final madeProgress = newNewest != null && newNewest > cursor;
      if (madeProgress) _newestHistoryCursors[chatId] = newNewest;
      _historyStates[chatId] = current.copyWith(
        hasNewerMessages: messages.isNotEmpty && madeProgress,
        isLoadingNewer: false,
      );
      _refreshThreadMessages(chatId);
      notifyListeners();
    } on Object {
      if (!_disposed) {
        _historyStates[chatId] = current.copyWith(
          isLoadingNewer: false,
          newerLoadFailed: true,
        );
        notifyListeners();
      }
    } finally {
      _historyLoads.remove(chatId);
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

  int? _newestMessageId(ChatId chatId) {
    final ids = _messages
        .messagesFor(chatId)
        .map((message) => message.identity.messageId)
        .where((id) => id > 0);
    if (ids.isEmpty) return null;
    return ids.reduce((left, right) => left > right ? left : right);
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
