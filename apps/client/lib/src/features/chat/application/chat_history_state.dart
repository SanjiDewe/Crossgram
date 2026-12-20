enum ChatHistoryPhase { notStarted, loading, loaded, failed }

/// UI-only state for one chat's TDLib history requests.
///
/// Message content remains in the in-memory reducer and TDLib's local database;
/// this object holds only loading and pagination metadata.
final class ChatHistoryState {
  const ChatHistoryState({
    required this.phase,
    this.hasOlderMessages = false,
    this.hasNewerMessages = false,
    this.isLoadingOlder = false,
    this.isLoadingNewer = false,
    this.olderLoadFailed = false,
    this.newerLoadFailed = false,
  });

  const ChatHistoryState.notStarted()
    : this(phase: ChatHistoryPhase.notStarted);

  const ChatHistoryState.loading() : this(phase: ChatHistoryPhase.loading);

  const ChatHistoryState.failed() : this(phase: ChatHistoryPhase.failed);

  final ChatHistoryPhase phase;
  final bool hasOlderMessages;
  final bool hasNewerMessages;
  final bool isLoadingOlder;
  final bool isLoadingNewer;
  final bool olderLoadFailed;
  final bool newerLoadFailed;

  ChatHistoryState copyWith({
    ChatHistoryPhase? phase,
    bool? hasOlderMessages,
    bool? hasNewerMessages,
    bool? isLoadingOlder,
    bool? isLoadingNewer,
    bool? olderLoadFailed,
    bool? newerLoadFailed,
  }) => ChatHistoryState(
    phase: phase ?? this.phase,
    hasOlderMessages: hasOlderMessages ?? this.hasOlderMessages,
    hasNewerMessages: hasNewerMessages ?? this.hasNewerMessages,
    isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
    isLoadingNewer: isLoadingNewer ?? this.isLoadingNewer,
    olderLoadFailed: olderLoadFailed ?? this.olderLoadFailed,
    newerLoadFailed: newerLoadFailed ?? this.newerLoadFailed,
  );
}
