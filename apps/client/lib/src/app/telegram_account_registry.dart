import 'dart:convert';

import '../core/security/secure_secret_store.dart';
import '../telegram/domain/telegram_account_profile.dart';

/// Persists the list and active selection without storing authentication data.
///
/// The registry is intentionally small and replaceable. TDLib remains the
/// source of truth for each account's chats and authorization state.
final class TelegramAccountRegistry {
  TelegramAccountRegistry(this._storage);

  static const _storageKey = 'crossgram.telegram.account_registry.v1';
  final SecureStoragePort _storage;

  Future<TelegramAccountRegistrySnapshot> load() async {
    final raw = await _storage.read(_storageKey);
    if (raw == null || raw.isEmpty) {
      return const TelegramAccountRegistrySnapshot.empty();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const TelegramAccountRegistrySnapshot.empty();
      final accounts = <TelegramAccountProfile>[];
      final rawAccounts = decoded['accounts'];
      if (rawAccounts is List) {
        for (final item in rawAccounts) {
          final account = TelegramAccountProfile.fromJson(item);
          if (account != null &&
              accounts.every(
                (existing) => existing.accountKey != account.accountKey,
              )) {
            accounts.add(account);
          }
        }
      }
      final active = decoded['activeAccountKey'];
      final activeKey =
          active is String &&
              accounts.any((account) => account.accountKey == active)
          ? active
          : accounts.isEmpty
          ? null
          : accounts.first.accountKey;
      return TelegramAccountRegistrySnapshot(
        accounts: List.unmodifiable(accounts),
        activeAccountKey: activeKey,
      );
    } on Object {
      // Corrupt metadata must fail closed and never prevent Telegram startup.
      return const TelegramAccountRegistrySnapshot.empty();
    }
  }

  Future<TelegramAccountRegistrySnapshot> upsert(
    TelegramAccountProfile account, {
    bool makeActive = false,
  }) async {
    final current = await load();
    final accounts = [...current.accounts];
    final index = accounts.indexWhere(
      (item) => item.accountKey == account.accountKey,
    );
    if (index == -1) {
      accounts.add(account);
    } else {
      accounts[index] = account;
    }
    final next = TelegramAccountRegistrySnapshot(
      accounts: List.unmodifiable(accounts),
      activeAccountKey: makeActive || current.activeAccountKey == null
          ? account.accountKey
          : current.activeAccountKey,
    );
    await _save(next);
    return next;
  }

  Future<TelegramAccountRegistrySnapshot> setActive(String accountKey) async {
    final current = await load();
    if (!current.contains(accountKey)) {
      throw ArgumentError.value(accountKey, 'accountKey', 'account is unknown');
    }
    final next = current.copyWith(activeAccountKey: accountKey);
    await _save(next);
    return next;
  }

  Future<TelegramAccountRegistrySnapshot> remove(String accountKey) async {
    final current = await load();
    final accounts = current.accounts
        .where((account) => account.accountKey != accountKey)
        .toList(growable: false);
    final next = TelegramAccountRegistrySnapshot(
      accounts: accounts,
      activeAccountKey: current.activeAccountKey == accountKey
          ? (accounts.isEmpty ? null : accounts.first.accountKey)
          : current.activeAccountKey,
    );
    await _save(next);
    return next;
  }

  Future<void> _save(TelegramAccountRegistrySnapshot snapshot) =>
      _storage.write(
        _storageKey,
        jsonEncode({
          'activeAccountKey': snapshot.activeAccountKey,
          'accounts': snapshot.accounts
              .map((account) => account.toJson())
              .toList(),
        }),
      );

  static String accountKeyForUserId(int userId) {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    return 'telegram-$userId';
  }
}

final class TelegramAccountRegistrySnapshot {
  const TelegramAccountRegistrySnapshot({
    required this.accounts,
    required this.activeAccountKey,
  });

  const TelegramAccountRegistrySnapshot.empty()
    : accounts = const [],
      activeAccountKey = null;

  final List<TelegramAccountProfile> accounts;
  final String? activeAccountKey;

  TelegramAccountProfile? get activeAccount => activeAccountKey == null
      ? null
      : accounts.cast<TelegramAccountProfile?>().firstWhere(
          (account) => account?.accountKey == activeAccountKey,
          orElse: () => null,
        );

  bool contains(String accountKey) =>
      accounts.any((account) => account.accountKey == accountKey);

  /// Resolves the TDLib storage namespace for an account identity.
  ///
  /// A null result deliberately selects the legacy single-account layout.
  String? storageAccountKeyFor(String accountKey) {
    final account = accounts.cast<TelegramAccountProfile?>().firstWhere(
      (item) => item?.accountKey == accountKey,
      orElse: () => null,
    );
    if (account != null) return account.storageAccountKey;
    return accountKey.startsWith('pending-') ? accountKey : null;
  }

  TelegramAccountRegistrySnapshot copyWith({String? activeAccountKey}) =>
      TelegramAccountRegistrySnapshot(
        accounts: accounts,
        activeAccountKey: activeAccountKey ?? this.activeAccountKey,
      );
}
