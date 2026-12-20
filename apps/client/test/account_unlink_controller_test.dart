import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/core/security/backend_session_api.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/features/auth/application/account_unlink_controller.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_client_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

final class UnlinkBackend implements BackendDeviceRevocationPort {
  UnlinkBackend(this.events, {this.failure});

  final List<String> events;
  final Object? failure;

  @override
  Future<void> revokeForUnlink() async {
    events.add('backend');
    if (failure != null) throw failure!;
  }
}

final class UnlinkStorage implements SecureStoragePort {
  UnlinkStorage(this.events) {
    for (final secret in SecureSecret.values) {
      values[secret.storageKey] = 'secret';
    }
  }

  final List<String> events;
  final Map<String, String> values = {};
  final Set<String> undeletable = {};

  @override
  Future<void> delete(String key) async {
    if (!events.contains('secrets')) events.add('secrets');
    if (!undeletable.contains(key)) values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

final class UnlinkTelegram implements TelegramClientPort {
  UnlinkTelegram(this.events, this.deletion, {this.failure});

  final List<String> events;
  final LocalTelegramDeletionResult deletion;
  final Object? failure;

  @override
  Stream<TelegramUpdate> get updates => const Stream.empty();

  @override
  Future<void> close() async {}

  @override
  Future<LocalTelegramDeletionResult> destroyLocalSession() async {
    events.add('telegram');
    if (failure != null) throw failure!;
    return deletion;
  }

  @override
  Future<TelegramAccount> getMe() => throw UnimplementedError();

  @override
  Future<List<TelegramChatSummary>> loadChats({required int limit}) =>
      throw UnimplementedError();

  @override
  Future<TelegramSendReconciliation> reconcileTextSend({
    required ChatId chatId,
    required String idempotencyKey,
  }) => throw UnimplementedError();

  @override
  Future<TelegramSendReceipt> sendText({
    required ChatId chatId,
    required String text,
    required String idempotencyKey,
    int? messageThreadId,
  }) => throw UnimplementedError();

  @override
  Future<void> start(TelegramClientConfiguration configuration) async {}
}

const completeTelegramDeletion = LocalTelegramDeletionResult(
  databaseDeleted: true,
  encryptionKeyDeleted: true,
  cacheDeleted: true,
);

void main() {
  test(
    'requires explicit confirmation before any destructive action',
    () async {
      final events = <String>[];
      final storage = UnlinkStorage(events);
      final controller = AccountUnlinkController(
        backend: UnlinkBackend(events),
        telegram: UnlinkTelegram(events, completeTelegramDeletion),
        secrets: SecureSecretStore(storage),
      );

      await expectLater(
        controller.unlink(confirmed: false),
        throwsArgumentError,
      );

      expect(events, isEmpty);
      expect(storage.values, isNotEmpty);
    },
  );

  test(
    'revokes backend before deleting TDLib and every local secret',
    () async {
      final events = <String>[];
      final storage = UnlinkStorage(events);
      final result = await AccountUnlinkController(
        backend: UnlinkBackend(events),
        telegram: UnlinkTelegram(events, completeTelegramDeletion),
        secrets: SecureSecretStore(storage),
      ).unlink(confirmed: true);

      expect(events, ['backend', 'telegram', 'secrets']);
      expect(result.isComplete, isTrue);
      expect(storage.values, isEmpty);
    },
  );

  test(
    'backend failure still deletes local state after explicit confirmation',
    () async {
      final events = <String>[];
      final storage = UnlinkStorage(events);
      final result = await AccountUnlinkController(
        backend: UnlinkBackend(events, failure: StateError('offline')),
        telegram: UnlinkTelegram(events, completeTelegramDeletion),
        secrets: SecureSecretStore(storage),
      ).unlink(confirmed: true);

      expect(events, ['backend', 'telegram', 'secrets']);
      expect(result.backendRevoked, isFalse);
      expect(result.errorCode, 'backend_revoke_failed');
      expect(result.localCleanupComplete, isTrue);
      expect(result.isComplete, isFalse);
      expect(storage.values, isEmpty);
    },
  );

  test(
    'reports partial TDLib deletion but still attempts every secret',
    () async {
      final events = <String>[];
      final storage = UnlinkStorage(events);
      final result = await AccountUnlinkController(
        backend: UnlinkBackend(events),
        telegram: UnlinkTelegram(
          events,
          const LocalTelegramDeletionResult(
            databaseDeleted: false,
            encryptionKeyDeleted: true,
            cacheDeleted: true,
          ),
        ),
        secrets: SecureSecretStore(storage),
      ).unlink(confirmed: true);

      expect(events, ['backend', 'telegram', 'secrets']);
      expect(result.errorCode, 'telegram_cleanup_incomplete');
      expect(result.isComplete, isFalse);
      expect(storage.values.keys, {'tdlib_database_encryption_key'});
    },
  );
}
