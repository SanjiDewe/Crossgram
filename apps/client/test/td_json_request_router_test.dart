import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_ffi.dart';
import 'package:sanovabase_client/src/telegram/infrastructure/td_json_request_router.dart';

final class FakeTdJsonNativePort implements TdJsonNativePort {
  int createdClientId = 17;
  final sent = <({int clientId, Map<String, dynamic> request})>[];
  final incoming = Queue<String>();
  String? executeResponse;

  @override
  int createClientId() => createdClientId;

  @override
  String? execute(String requestJson) => executeResponse;

  @override
  String? receive(Duration timeout) =>
      incoming.isEmpty ? null : incoming.removeFirst();

  @override
  void send(int clientId, String requestJson) {
    sent.add((clientId: clientId, request: jsonDecode(requestJson)));
  }
}

void main() {
  test(
    'adds private correlation and completes only matching response',
    () async {
      final native = FakeTdJsonNativePort();
      final router = TdJsonRequestRouter(native);

      final responseFuture = router.send({'@type': 'getMe'});
      final extra = native.sent.single.request['@extra'];
      expect(native.sent.single.clientId, 17);
      expect(extra, 'sanovabase-1');
      native.incoming.add(
        jsonEncode({
          '@type': 'user',
          'id': '42',
          '@extra': extra,
          '@client_id': 17,
        }),
      );

      expect(router.routeNext(), isTrue);
      expect((await responseFuture)['id'], '42');
      await router.close();
    },
  );

  test('routes uncorrelated object as ordered update', () async {
    final native = FakeTdJsonNativePort();
    final router = TdJsonRequestRouter(native);
    final update = router.updates.first;
    native.incoming.add(
      jsonEncode({'@type': 'updateConnectionState', '@client_id': 17}),
    );

    router.routeNext();

    expect((await update)['@type'], 'updateConnectionState');
    await router.close();
  });

  test(
    'ignores another TDLib client without completing local request',
    () async {
      final native = FakeTdJsonNativePort();
      final router = TdJsonRequestRouter(native);
      final responseFuture = router.send({'@type': 'getMe'});
      var completed = false;
      responseFuture.whenComplete(() => completed = true);
      native.incoming.add(jsonEncode({'@type': 'user', '@client_id': 99}));

      expect(router.routeNext(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(completed, isFalse);

      final extra = native.sent.single.request['@extra'];
      native.incoming.add(
        jsonEncode({'@type': 'user', '@client_id': 17, '@extra': extra}),
      );
      router.routeNext();
      await responseFuture;
      await router.close();
    },
  );

  test('rejects caller-owned correlation and malformed responses', () async {
    final native = FakeTdJsonNativePort();
    final router = TdJsonRequestRouter(native);

    expect(
      () => router.send({'@type': 'getMe', '@extra': 'unsafe'}),
      throwsArgumentError,
    );
    native.incoming.add('[]');
    expect(() => router.routeNext(), throwsA(isA<TdJsonProtocolException>()));
    await router.close();
  });

  test('close fails pending requests and rejects future sends', () async {
    final router = TdJsonRequestRouter(FakeTdJsonNativePort());
    final pending = router.send({'@type': 'getMe'});
    final pendingExpectation = expectLater(
      pending,
      throwsA(isA<TdJsonProtocolException>()),
    );

    await router.close();

    await pendingExpectation;
    expect(() => router.send({'@type': 'getMe'}), throwsStateError);
  });
}
