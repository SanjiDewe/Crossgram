import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_incoming_message_notifier.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class _FakeNotifications implements MessageNotificationPort {
  int initializeCalls = 0;
  int clearCalls = 0;
  final shown = <({int id, String title, String body})>[];
  final removed = <int>[];

  @override
  Future<void> initialize() async {
    initializeCalls++;
  }

  @override
  Future<void> clearAll() async {
    clearCalls++;
  }

  @override
  @override
  Future<void> remove({required int id}) async {
    removed.add(id);
  }

  @override
  Future<void> showIncoming({
    required int id,
    required String title,
    required String body,
  }) async {
    shown.add((id: id, title: title, body: body));
  }
}

void main() {
  test(
    'shows each TDLib notification once and applies TDLib removals',
    () async {
      final updates = StreamController<TelegramUpdate>.broadcast();
      final notifications = _FakeNotifications();
      final notifier = TelegramIncomingMessageNotifier(
        updates: updates.stream,
        notifications: notifications,
      );
      const incoming = TelegramIncomingNotificationUpdate(notificationId: 99);
      updates.add(incoming);
      updates.add(incoming);
      await Future<void>.delayed(Duration.zero);
      await notifier.start();
      await notifier.start();
      updates.add(const TelegramNotificationRemovedUpdate(99));
      await Future<void>.delayed(Duration.zero);

      expect(notifications.initializeCalls, 1);
      expect(notifications.shown, hasLength(1));
      expect(notifications.shown.single.title, 'Sanovabase');
      expect(notifications.shown.single.id, 99);
      expect(notifications.shown.single.body, 'New message');
      expect(notifications.removed, [99]);
      await notifier.close();
      await updates.close();
    },
  );
}
