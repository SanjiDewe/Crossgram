// Public dependency names intentionally initialize private ownership fields.
// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import '../domain/telegram_models.dart';

abstract interface class MessageNotificationPort {
  Future<void> initialize();

  Future<void> clearAll();

  Future<void> remove({required int id});

  Future<void> showIncoming({
    required int id,
    required String title,
    required String body,
  });
}

/// Mirrors the TDLib notification stream to local OS alerts.
/// Notification text is deliberately omitted from the OS preview.
final class TelegramIncomingMessageNotifier {
  TelegramIncomingMessageNotifier({
    required Stream<TelegramUpdate> updates,
    required MessageNotificationPort notifications,
  }) : _updates = updates,
       _notifications = notifications {
    _subscription = _updates.listen(_onUpdate);
  }

  final Stream<TelegramUpdate> _updates;
  final MessageNotificationPort _notifications;
  final _nativeIds = <int, int>{};
  final _pending = <int, TelegramIncomingNotificationUpdate>{};
  StreamSubscription<TelegramUpdate>? _subscription;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    await _notifications.initialize();
    _started = true;
    for (final update in _pending.values) {
      _show(update);
    }
    _pending.clear();
  }

  void _onUpdate(TelegramUpdate update) {
    if (!_started) {
      if (update is TelegramNotificationRemovedUpdate) {
        _pending.remove(update.notificationId);
      } else if (update is TelegramIncomingNotificationUpdate &&
          update.notificationId > 0) {
        _pending[update.notificationId] = update;
        if (_pending.length > 100) _pending.remove(_pending.keys.first);
      }
      return;
    }
    if (update is TelegramNotificationRemovedUpdate) {
      final id = _nativeIds.remove(update.notificationId);
      if (id != null) {
        unawaited(_notifications.remove(id: id).catchError((Object _) {}));
      }
      return;
    }
    if (update is! TelegramIncomingNotificationUpdate) return;
    _show(update);
  }

  void _show(TelegramIncomingNotificationUpdate update) {
    if (update.notificationId <= 0) return;
    // TDLib notification IDs persist across restarts. Reusing the ID makes an
    // OS notification update in place instead of creating a duplicate alert.
    final id = _nativeIds.putIfAbsent(
      update.notificationId,
      () => update.notificationId <= 0x7fffffff
          ? update.notificationId
          : update.notificationId % 0x7fffffff,
    );
    unawaited(
      _notifications
          .showIncoming(id: id, title: 'Sanovabase', body: 'New message')
          .catchError((Object _) {}),
    );
  }

  Future<void> clearAll() async {
    _started = false;
    await _subscription?.cancel();
    _subscription = null;
    _pending.clear();
    _nativeIds.clear();
    await _notifications.clearAll();
  }

  Future<void> close() async {
    _started = false;
    await _subscription?.cancel();
    _subscription = null;
  }
}
