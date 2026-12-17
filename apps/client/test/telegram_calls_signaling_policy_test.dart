import 'package:flutter_test/flutter_test.dart';

import 'package:sanovabase_client/src/telegram/infrastructure/telegram_calls_signaling_policy.dart';

void main() {
  test('rejects oversized signaling before a queue copy is made', () {
    final budget = TelegramCallsSignalingBudget();
    final oversized = List<int>.filled(
      TelegramCallsSignalingPolicy.maxPayloadBytes + 1,
      0,
    );

    expect(budget.enqueue(oversized), isFalse);
    expect(budget.pendingCount, 0);
    expect(budget.pendingBytes, 0);
  });

  test('bounds pending signaling queue by count and bytes', () {
    final budget = TelegramCallsSignalingBudget();
    final data = List<int>.filled(1024, 0);

    for (var i = 0; i < TelegramCallsSignalingPolicy.maxPendingMessages; i++) {
      expect(budget.enqueue(data), isTrue);
    }
    expect(budget.enqueue(data), isFalse);
    expect(
      budget.pendingCount,
      TelegramCallsSignalingPolicy.maxPendingMessages,
    );
  });

  test('rate limits repeated signaling in one window', () {
    final budget = TelegramCallsSignalingBudget();
    final now = DateTime.utc(2026, 12, 17);

    for (
      var i = 0;
      i < TelegramCallsSignalingPolicy.maxMessagesPerWindow;
      i++
    ) {
      expect(budget.acceptRate(now), isTrue);
    }
    expect(budget.acceptRate(now), isFalse);
    expect(
      budget.acceptRate(now.add(TelegramCallsSignalingPolicy.rateWindow)),
      isTrue,
    );
  });
}
