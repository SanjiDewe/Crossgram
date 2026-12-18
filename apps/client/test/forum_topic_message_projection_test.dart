import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/application/forum_topic_message_projection.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

LocalMessageState message({required int id, required int? topic}) =>
    LocalMessageState(
      identity: MessageIdentity(chatId: const ChatId(42), messageId: id),
      originalText: '$id',
      isOutgoing: false,
      delivery: TelegramUpdateDelivery.synchronized,
      messageThreadId: topic,
    );

void main() {
  test('null topic returns a mutable empty projection', () {
    final projected = projectForumTopicMessages(
      chatId: const ChatId(42),
      topicId: null,
      topicMessages: const [],
      threadMessages: const [],
    );

    expect(projected, isEmpty);
    projected.add(message(id: 1, topic: null));
    expect(projected, hasLength(1));
  });

  test(
    'topic projection merges immutable sources once and sorts by message id',
    () {
      final projected = projectForumTopicMessages(
        chatId: const ChatId(42),
        topicId: 7,
        topicMessages: List<LocalMessageState>.unmodifiable([
          message(id: 4, topic: 7),
          message(id: 2, topic: 7),
        ]),
        threadMessages: List<LocalMessageState>.unmodifiable([
          message(id: 3, topic: 7),
          message(id: 4, topic: 7),
          message(id: 9, topic: 8),
        ]),
      );

      expect(projected.map((item) => item.identity.messageId), [2, 3, 4]);
    },
  );
}
