enum ChatHistoryPhase { notStarted, loading, loaded, failed }

/// UI-only state for one chat's TDLib history requests.
///
/// Message content remains in the in-memory reducer and TDLib's local database;
/// this object holds only loading and pagination metadata.
final class ChatHistoryState {
  const ChatHistoryState({
    required this.phase,
    this.hasOlderMessages = false,
    this.isLoadingOlder = false,
    this.olderLoadFailed = false,
  });

  const ChatHistoryState.notStarted()
    : this(phase: ChatHistoryPhase.notStarted);

  const ChatHistoryState.loading() : this(phase: ChatHistoryPhase.loading);

  const ChatHistoryState.failed() : this(phase: ChatHistoryPhase.failed);

  final ChatHistoryPhase phase;
  final bool hasOlderMessages;
  final bool isLoadingOlder;
  final bool olderLoadFailed;

  ChatHistoryState copyWith({
    ChatHistoryPhase? phase,
    bool? hasOlderMessages,
    bool? isLoadingOlder,
    bool? olderLoadFailed,
  }) => ChatHistoryState(
    phase: phase ?? this.phase,
    hasOlderMessages: hasOlderMessages ?? this.hasOlderMessages,
    isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
    olderLoadFailed: olderLoadFailed ?? this.olderLoadFailed,
  );
}
