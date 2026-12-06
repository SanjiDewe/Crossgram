// The private fields intentionally receive public dependency names at the
// boundary so callers cannot access controller internals.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_chat_history_port.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../../payment/infrastructure/backend_payment_api.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../../translation/application/incoming_translation_controller.dart';
import '../../translation/application/translation_preferences.dart';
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
  final _historyLoaded = <ChatId>{};
  StreamSubscription<TelegramUpdate>? _updatesSubscription;

  TelegramConnectionState _connectionState = TelegramConnectionState.closed;
  TelegramAccount? _account;
  SubscriptionOverview? _subscription;
  PaymentHistory? _paymentHistory;
  bool _started = false;
  bool _disposed = false;
  Future<void>? _hydrateFuture;

  ChatListPresentationState get presentationState => ChatListPresentationState(
    connectionState: _connectionState,
    account: _account,
    threads: List<ChatThreadPresentation>.unmodifiable(_threads.values),
    subscription: _subscription,
    paymentHistory: _paymentHistory,
  );

  TranslationPreferences get preferences => _preferences;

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

  Future<void> loadChatHistory(ChatId chatId, {int limit = 100}) async {
    _ensureUsable();
    final history = _telegramClient is TelegramChatHistoryPort
        ? _telegramClient as TelegramChatHistoryPort
        : null;
    if (history == null ||
        _historyLoaded.contains(chatId) ||
        !_historyLoads.add(chatId)) {
      return;
    }
    try {
      final messages = await history.loadHistory(chatId: chatId, limit: limit);
      for (final message in messages) {
        if (message.chatId != chatId ||
            message.delivery != TelegramUpdateDelivery.synchronized) {
          throw StateError('history adapter returned an invalid message');
        }
        _messages.apply(message);
      }
      _historyLoaded.add(chatId);
      _refreshThreadMessages(chatId);
      notifyListeners();
    } finally {
      _historyLoads.remove(chatId);
    }
  }

  Future<void> downloadMedia(int fileId) async {
    _ensureUsable();
    final media = _telegramClient;
    if (media is! TelegramMediaPort) {
      throw StateError('Telegram media download is unavailable');
    }
    await (media as TelegramMediaPort).downloadFile(fileId);
  }

  Future<void> _hydrate() {
    return _hydrateFuture ??= _hydrateOnce().whenComplete(() {
      _hydrateFuture = null;
    });
  }

  Future<void> _hydrateOnce() async {
    try {
      _account = await _telegramClient.getMe();
      final summaries = await _telegramClient.loadChats(limit: 100);
      for (final summary in summaries) {
        _threads.putIfAbsent(
          summary.chatId,
          () => ChatThreadPresentation(
            summary: summary,
            messages: List<LocalMessageState>.unmodifiable(
              _messages.messages.where(
                (message) => message.identity.chatId == summary.chatId,
              ),
            ),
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
    } on Object {
      // Connection state remains authoritative; a transient hydrate failure is
      // retried on the next ready event and is not reported as fake data.
    }
  }

  void _onUpdate(TelegramUpdate update) {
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
          messages: List<LocalMessageState>.unmodifiable(
            _messages.messages.where(
              (message) => message.identity.chatId == entry.key,
            ),
          ),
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
          messages: List<LocalMessageState>.unmodifiable(
            _messages.messages.where(
              (message) => message.identity.chatId == chatId,
            ),
          ),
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
      messages: List<LocalMessageState>.unmodifiable(
        _messages.messages.where(
          (message) => message.identity.chatId == chatId,
        ),
      ),
    );
  }

  void _ensureUsable() {
    if (_disposed) {
      throw StateError('Telegram runtime controller is disposed');
    }
  }
}
