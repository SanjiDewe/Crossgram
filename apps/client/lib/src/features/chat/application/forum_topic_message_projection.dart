import '../domain/chat_id.dart';
import 'chat_message_reducer.dart';

/// Combines the topic-local reducer with the runtime projection without ever
/// mutating a caller-owned or immutable list.
List<LocalMessageState> projectForumTopicMessages({
  required ChatId chatId,
  required int? topicId,
  required Iterable<LocalMessageState> topicMessages,
  required Iterable<LocalMessageState> threadMessages,
}) {
  if (topicId == null) return <LocalMessageState>[];

  final projected = <LocalMessageState>[];
  final seen = <MessageIdentity>{};
  for (final message in topicMessages) {
    if (message.identity.chatId == chatId &&
        message.messageThreadId == topicId &&
        seen.add(message.identity)) {
      projected.add(message);
    }
  }
  for (final message in threadMessages) {
    if (message.messageThreadId == topicId && seen.add(message.identity)) {
      projected.add(message);
    }
  }
  projected.sort(
    (left, right) =>
        left.identity.messageId.compareTo(right.identity.messageId),
  );
  return projected;
}
