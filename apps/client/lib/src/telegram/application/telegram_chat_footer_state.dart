/// The mutually exclusive footer states used by Telegram chat views.
///
/// A chat must never render a disabled composer while its send capability is
/// unknown or denied. This mirrors Unigram's ChatFooterState model, where the
/// footer is either a composer, an informational restriction, or an action.
enum TelegramChatFooterState { loading, composer, restricted }
