import '../../../core/security/backend_session_api.dart';
import '../../../core/security/secure_secret_store.dart';
import '../../../telegram/application/telegram_client_port.dart';
import '../../../telegram/domain/telegram_models.dart';

final class AccountUnlinkResult {
  const AccountUnlinkResult({
    required this.backendRevoked,
    required this.telegramDeletion,
    required this.secretDeletion,
    this.errorCode,
  });

  final bool backendRevoked;
  final LocalTelegramDeletionResult? telegramDeletion;
  final SecretDeletionResult? secretDeletion;
  final String? errorCode;

  bool get isComplete =>
      backendRevoked &&
      (telegramDeletion?.isComplete ?? false) &&
      (secretDeletion?.isComplete ?? false) &&
      errorCode == null;
}

abstract interface class AccountUnlinkPort {
  Future<AccountUnlinkResult> unlink({required bool confirmed});
}

final class AccountUnlinkController implements AccountUnlinkPort {
  factory AccountUnlinkController({
    required BackendDeviceRevocationPort backend,
    required TelegramClientPort telegram,
    required SecureSecretStore secrets,
  }) => AccountUnlinkController._(backend, telegram, secrets);

  const AccountUnlinkController._(this._backend, this._telegram, this._secrets);

  final BackendDeviceRevocationPort _backend;
  final TelegramClientPort _telegram;
  final SecureSecretStore _secrets;

  @override
  Future<AccountUnlinkResult> unlink({required bool confirmed}) async {
    if (!confirmed) {
      throw ArgumentError.value(
        confirmed,
        'confirmed',
        'destructive unlink requires explicit confirmation',
      );
    }
    try {
      await _backend.revokeForUnlink();
    } on Object {
      return const AccountUnlinkResult(
        backendRevoked: false,
        telegramDeletion: null,
        secretDeletion: null,
        errorCode: 'backend_revoke_failed',
      );
    }

    LocalTelegramDeletionResult? telegramDeletion;
    String? errorCode;
    try {
      telegramDeletion = await _telegram.destroyLocalSession();
      if (!telegramDeletion.isComplete) {
        errorCode = 'telegram_cleanup_incomplete';
      }
    } on Object {
      errorCode = 'telegram_cleanup_failed';
    }

    SecretDeletionResult? secretDeletion;
    try {
      secretDeletion = await _secrets.clearForUnlink();
      if (!secretDeletion.isComplete) {
        errorCode ??= 'secret_cleanup_incomplete';
      }
    } on Object {
      errorCode ??= 'secret_cleanup_failed';
    }
    return AccountUnlinkResult(
      backendRevoked: true,
      telegramDeletion: telegramDeletion,
      secretDeletion: secretDeletion,
      errorCode: errorCode,
    );
  }
}
