import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/app/telegram_account_registry.dart';
import 'package:sanovabase_client/src/core/security/secure_secret_store.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_account_profile.dart';

final class _MemoryStorage implements SecureStoragePort {
  final values = <String, String>{};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  TelegramAccountProfile account(String key, int id) => TelegramAccountProfile(
    accountKey: key,
    userId: id,
    displayName: 'User $id',
  );

  test('upserts accounts and preserves an explicit active selection', () async {
    final registry = TelegramAccountRegistry(_MemoryStorage());
    await registry.upsert(account('telegram-1', 1));
    await registry.upsert(account('telegram-2', 2), makeActive: true);

    final snapshot = await registry.load();
    expect(snapshot.accounts, hasLength(2));
    expect(snapshot.activeAccountKey, 'telegram-2');
    expect(snapshot.activeAccount?.userId, 2);
  });

  test('rejects switching to an account not in the registry', () async {
    final registry = TelegramAccountRegistry(_MemoryStorage());
    await expectLater(registry.setActive('telegram-404'), throwsArgumentError);
  });

  test('removing the active account selects the next account', () async {
    final registry = TelegramAccountRegistry(_MemoryStorage());
    await registry.upsert(account('telegram-1', 1));
    await registry.upsert(account('telegram-2', 2));
    await registry.remove('telegram-1');

    final snapshot = await registry.load();
    expect(snapshot.accounts.single.accountKey, 'telegram-2');
    expect(snapshot.activeAccountKey, 'telegram-2');
  });

  test('account keys are stable and do not contain display metadata', () {
    expect(TelegramAccountRegistry.accountKeyForUserId(123), 'telegram-123');
    expect(
      () => TelegramAccountRegistry.accountKeyForUserId(0),
      throwsArgumentError,
    );
  });

  test('legacy account identity keeps the legacy storage layout', () async {
    final registry = TelegramAccountRegistry(_MemoryStorage());
    await registry.upsert(account('telegram-1', 1), makeActive: true);

    final snapshot = await registry.load();
    expect(snapshot.storageAccountKeyFor('telegram-1'), isNull);
  });

  test('canonical account can retain a pending storage namespace', () async {
    final registry = TelegramAccountRegistry(_MemoryStorage());
    await registry.upsert(
      TelegramAccountProfile(
        accountKey: 'telegram-1',
        userId: 1,
        displayName: 'User 1',
        storageAccountKey: 'pending-123',
      ),
      makeActive: true,
    );

    final snapshot = await registry.load();
    expect(snapshot.storageAccountKeyFor('telegram-1'), 'pending-123');
  });
}
