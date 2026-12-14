enum ChatHistoryPhase { notStarted, loading, loaded, failed }

/// UI-only state for one chat's TDLib history requests.
///
/// Message content remains in the in-memory reducer and TDLib's local database;
/// this object holds only loading and pagination metadata.
final class ChatHistoryState {
  const ChatHistoryState({required this.phase});

  const ChatHistoryState.notStarted()
    : this(phase: ChatHistoryPhase.notStarted);

  const ChatHistoryState.loading() : this(phase: ChatHistoryPhase.loading);

  const ChatHistoryState.failed() : this(phase: ChatHistoryPhase.failed);

  final ChatHistoryPhase phase;
}
