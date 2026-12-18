import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/media_auto_download_coordinator.dart';
import 'package:sanovabase_client/src/features/chat/application/media_auto_download_policy.dart';
import 'package:sanovabase_client/src/features/chat/application/media_network_connectivity_port.dart';
import 'package:sanovabase_client/src/features/chat/domain/chat_id.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/application/telegram_media_port.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

void main() {
  test('downloads visible primary media and optional thumbnail once', () async {
    final media = _FakeMedia();
    final network = _FakeNetwork(MediaAutoDownloadNetwork.wifi);
    final preferences = TranslationPreferences(defaultTargetLanguage: 'English')
      ..setAutoDownloadWifi(true);
    final coordinator = MediaAutoDownloadCoordinator(
      media: media,
      preferences: preferences,
      network: network,
    );

    coordinator.updateVisibleMedia([
      const TelegramMediaAttachment(
        kind: TelegramMediaKind.photo,
        fileId: 8,
        thumbnailFileId: 9,
        fileSize: 1024,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(media.downloads, [9, 8]);
    await coordinator.close();
  });

  test('re-evaluates visible media after a network change', () async {
    final media = _FakeMedia();
    final network = _FakeNetwork(MediaAutoDownloadNetwork.offline);
    final preferences = TranslationPreferences(defaultTargetLanguage: 'English')
      ..setAutoDownloadWifi(true);
    final coordinator = MediaAutoDownloadCoordinator(
      media: media,
      preferences: preferences,
      network: network,
    );
    const attachment = TelegramMediaAttachment(
      kind: TelegramMediaKind.video,
      fileId: 12,
      fileSize: 2048,
    );

    coordinator.updateVisibleMedia([attachment]);
    await Future<void>.delayed(Duration.zero);
    expect(media.downloads, isEmpty);

    network.emit(MediaAutoDownloadNetwork.wifi);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(media.downloads, [12]);
    await coordinator.close();
  });

  test(
    'does not restart an active visible download on every rebuild',
    () async {
      final media = _FakeMedia();
      final network = _FakeNetwork(MediaAutoDownloadNetwork.wifi);
      final preferences = TranslationPreferences(
        defaultTargetLanguage: 'English',
      )..setAutoDownloadWifi(true);
      final coordinator = MediaAutoDownloadCoordinator(
        media: media,
        preferences: preferences,
        network: network,
      );
      const attachment = TelegramMediaAttachment(
        kind: TelegramMediaKind.video,
        fileId: 21,
        fileSize: 2048,
      );

      coordinator.updateVisibleMedia([attachment]);
      coordinator.updateVisibleMedia([attachment]);
      coordinator.updateVisibleMedia([attachment]);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(media.downloads, [21]);
      await coordinator.close();
    },
  );

  test('close detaches the network listener', () async {
    final media = _FakeMedia();
    final network = _FakeNetwork(MediaAutoDownloadNetwork.wifi);
    final preferences = TranslationPreferences(defaultTargetLanguage: 'English')
      ..setAutoDownloadWifi(true);
    final coordinator = MediaAutoDownloadCoordinator(
      media: media,
      preferences: preferences,
      network: network,
    );
    coordinator.updateVisibleMedia([
      const TelegramMediaAttachment(
        kind: TelegramMediaKind.photo,
        fileId: 18,
        fileSize: 1024,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);
    await coordinator.close();
    media.downloads.clear();
    network.emit(MediaAutoDownloadNetwork.cellular);
    await Future<void>.delayed(Duration.zero);
    expect(media.downloads, isEmpty);
  });
}

final class _FakeNetwork implements MediaNetworkConnectivity {
  _FakeNetwork(this.value);

  MediaAutoDownloadNetwork value;
  final StreamController<MediaAutoDownloadNetwork> _controller =
      StreamController<MediaAutoDownloadNetwork>.broadcast();

  void emit(MediaAutoDownloadNetwork next) {
    value = next;
    _controller.add(next);
  }

  @override
  Future<MediaAutoDownloadNetwork> current() async => value;

  @override
  Stream<MediaAutoDownloadNetwork> get changes => _controller.stream;

  @override
  Future<void> close() => _controller.close();
}

final class _FakeMedia implements TelegramMediaPort {
  final List<int> downloads = <int>[];

  @override
  Future<void> downloadFile(int fileId) async => downloads.add(fileId);

  @override
  Future<void> cancelDownloadFile(int fileId) async {}

  @override
  Future<TelegramSendReceipt> sendMedia({
    required ChatId chatId,
    required TelegramOutgoingMedia media,
    required String idempotencyKey,
    int? messageThreadId,
  }) => throw UnimplementedError();

  @override
  Future<List<int>> sendMediaAlbum({
    required ChatId chatId,
    required List<TelegramOutgoingMedia> media,
    int? messageThreadId,
  }) => throw UnimplementedError();
}
