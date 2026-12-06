import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/chat_message_reducer.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

void main() {
  test('TDLib file updates complete a message media local path', () {
    final reducer = ChatMessageReducer();
    const identity = MessageIdentity(chatId: ChatId(55), messageId: 90);
    reducer.apply(
      const TelegramMessageUpdate(
        chatId: ChatId(55),
        messageId: 90,
        text: '',
        isOutgoing: false,
        delivery: TelegramUpdateDelivery.synchronized,
        media: TelegramMediaAttachment(
          kind: TelegramMediaKind.photo,
          fileId: 910,
        ),
      ),
    );

    reducer.applyLocalFileUpdate(
      const TelegramLocalFileUpdate(
        fileId: 910,
        localPath: r'C:\tdlib\files\photo.jpg',
        isDownloadingCompleted: true,
        isDownloadingActive: false,
      ),
    );

    expect(
      reducer.message(identity)?.media?.localPath,
      r'C:\tdlib\files\photo.jpg',
    );
  });

  test(
    'incomplete file updates show progress without exposing a partial path',
    () {
      final reducer = ChatMessageReducer();
      const identity = MessageIdentity(chatId: ChatId(55), messageId: 90);
      reducer.apply(
        const TelegramMessageUpdate(
          chatId: ChatId(55),
          messageId: 90,
          text: '',
          isOutgoing: false,
          delivery: TelegramUpdateDelivery.synchronized,
          media: TelegramMediaAttachment(
            kind: TelegramMediaKind.photo,
            fileId: 910,
          ),
        ),
      );

      reducer.applyLocalFileUpdate(
        const TelegramLocalFileUpdate(
          fileId: 910,
          localPath: r'C:\tdlib\files\partial.jpg',
          isDownloadingCompleted: false,
          isDownloadingActive: true,
        ),
      );

      expect(reducer.message(identity)?.media?.localPath, isNull);
      expect(reducer.message(identity)?.media?.isDownloading, isTrue);
    },
  );
}
