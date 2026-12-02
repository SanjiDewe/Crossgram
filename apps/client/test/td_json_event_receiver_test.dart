import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_event_receiver.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_ffi.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_request_router.dart';

final class _FakeNative implements TdJsonNativePort {
  final incoming = Queue<String>();

  @override
  int createClientId() => 41;

  @override
  String? execute(String requestJson) => null;

  @override
  String? receive(Duration timeout) =>
      incoming.isEmpty ? null : incoming.removeFirst();

  @override
  void send(int clientId, String requestJson) {}
}

void main() {
  test('receiver drains a bounded ordered batch without blocking', () async {
    final native = _FakeNative();
    final router = TdJsonRequestRouter(native);
    final receiver = TdJsonEventReceiver(router, maxBatchSize: 2);
    final received = <int>[];
    final subscription = router.updates.listen(
      (update) => received.add(update['sequence'] as int),
    );
    for (var sequence = 1; sequence <= 3; sequence++) {
      native.incoming.add(
        jsonEncode({'@type': 'testUpdate', 'sequence': sequence}),
      );
    }

    expect(receiver.pump(), 2);
    await pumpEventQueue();
    expect(received, [1, 2]);
    expect(receiver.pump(), 1);
    await pumpEventQueue();
    expect(received, [1, 2, 3]);

    await subscription.cancel();
    await router.close();
  });
}
