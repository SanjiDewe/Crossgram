// The private fields intentionally receive public dependency names at the
// boundary so callers cannot access controller internals.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../../subscription/infrastructure/backend_subscription_api.dart';
import '../../translation/application/incoming_translation_controller.dart';
import '../../translation/application/translation_preferences.dart';
import '../domain/chat_id.dart';
import '../presentation/chat_list_screen.dart';
import 'chat_message_reducer.dart';

typedef SubscriptionOverviewLoader = Future<SubscriptionOverview> Function();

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
  }) : _telegramClient = telegramClient,
       _incomingTranslation = incomingTranslation,
       _messages = messages,
       _preferences = preferences,
       _subscriptionLoader = subscriptionLoader;

  final TelegramClientPort _telegramClient;
  final IncomingTranslationController _incomingTranslation;
  final TranslationPreferences _preferences;
  final SubscriptionOverviewLoader? _subscriptionLoader;
  final ChatMessageReducer _messages;
  final _threads = <ChatId, ChatThreadPresentation>{};
  StreamSubscription<TelegramUpdate>? _updatesSubscription;

  TelegramConnectionState _connectionState = TelegramConnectionState.closed;
  TelegramAccount? _account;
  SubscriptionOverview? _subscription;
  bool _started = false;
  bool _disposed = false;
  Future<void>? _hydrateFuture;

  ChatListPresentationState get presentationState => ChatListPresentationState(
    connectionState: _connectionState,
    account: _account,
    threads: List<ChatThreadPresentation>.unmodifiable(_threads.values),
    subscription: _subscription,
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

  Future<void> _hydrate() {
    return _hydrateFuture ??= _hydrateOnce().whenComplete(() {
      _hydrateFuture = null;
    });
  }

  Future<void> _hydrateOnce() async {
    try {
      _account = await _telegramClient.getMe();
      final summaries = await _telegramClient.loadPrivateChats(limit: 100);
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
      await refreshSubscription();
      notifyListeners();
    } on Object {
      // Connection state remains authoritative; a transient hydrate failure is
      // retried on the next ready event and is not reported as fake data.
    }
  }

  void _onUpdate(TelegramUpdate update) {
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
      final current = _threads[update.chatId];
      if (current != null) {
        _threads[update.chatId] = ChatThreadPresentation(
          summary: current.summary,
          messages: List<LocalMessageState>.unmodifiable(
            _messages.messages.where(
              (message) => message.identity.chatId == update.chatId,
            ),
          ),
        );
      }
      notifyListeners();
      unawaited(_translateAndNotify(update));
    }
  }

  Future<void> _translateAndNotify(TelegramMessageUpdate update) async {
    await _incomingTranslation.onTelegramMessage(update);
    notifyListeners();
  }

  void _ensureUsable() {
    if (_disposed) {
      throw StateError('Telegram runtime controller is disposed');
    }
  }
}
