/// TDLib-backed operations for the currently authenticated Telegram account.
///
/// This is intentionally separate from peer-profile reads: editing another
/// user's profile is never exposed through this contract.
abstract interface class TelegramAccountProfilePort {
  Future<void> updateMyProfile({
    required String firstName,
    required String lastName,
    required String bio,
  });
}
