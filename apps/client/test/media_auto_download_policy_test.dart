import 'package:flutter_test/flutter_test.dart';
import 'package:sanovabase_client/src/features/chat/application/media_auto_download_policy.dart';
import 'package:sanovabase_client/src/features/translation/application/translation_preferences.dart';
import 'package:sanovabase_client/src/telegram/domain/telegram_models.dart';

void main() {
  const policy = MediaAutoDownloadPolicy();

  TranslationPreferencesSnapshot preferences({
    bool wifi = false,
    bool cellular = false,
    int limitMb = 10,
  }) => TranslationPreferencesSnapshot(
    defaultTargetLanguage: 'Indonesian',
    sendDirectly: false,
    autoplayVideo: true,
    autoDownloadWifi: wifi,
    autoDownloadCellular: cellular,
    autoDownloadWifiLimitMb: limitMb,
    chatOverrides: const {},
  );

  TelegramMediaAttachment attachment({
    int? fileId = 7,
    int? fileSize = 1024,
    String? localPath,
    bool isDownloading = false,
  }) => TelegramMediaAttachment(
    kind: TelegramMediaKind.photo,
    fileId: fileId,
    fileSize: fileSize,
    localPath: localPath,
    isDownloading: isDownloading,
  );

  test('allows an eligible Wi-Fi item within the configured limit', () {
    expect(
      policy.decide(
        preferences: preferences(wifi: true),
        network: MediaAutoDownloadNetwork.wifi,
        attachment: attachment(),
      ),
      MediaAutoDownloadDecision.allowed,
    );
  });

  test('rejects disabled, unknown, and offline network paths', () {
    for (final network in [
      MediaAutoDownloadNetwork.wifi,
      MediaAutoDownloadNetwork.cellular,
      MediaAutoDownloadNetwork.unknown,
      MediaAutoDownloadNetwork.offline,
    ]) {
      expect(
        policy.decide(
          preferences: preferences(),
          network: network,
          attachment: attachment(),
        ),
        MediaAutoDownloadDecision.disabled,
      );
    }
  });

  test('enforces Wi-Fi per-item limit but does not cap cellular policy', () {
    final large = attachment(fileSize: 11 * 1024 * 1024);
    expect(
      policy.decide(
        preferences: preferences(wifi: true),
        network: MediaAutoDownloadNetwork.wifi,
        attachment: large,
      ),
      MediaAutoDownloadDecision.overLimit,
    );
    expect(
      policy.decide(
        preferences: preferences(cellular: true),
        network: MediaAutoDownloadNetwork.cellular,
        attachment: large,
      ),
      MediaAutoDownloadDecision.allowed,
    );
  });

  test('never implicitly downloads unavailable or already local files', () {
    for (final item in [
      attachment(fileId: null),
      attachment(fileSize: null),
      attachment(localPath: 'C:/media/photo.jpg'),
      attachment(isDownloading: true),
    ]) {
      expect(
        policy.decide(
          preferences: preferences(wifi: true),
          network: MediaAutoDownloadNetwork.wifi,
          attachment: item,
        ),
        MediaAutoDownloadDecision.unavailable,
      );
    }
  });
}
