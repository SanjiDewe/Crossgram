import '../../../telegram/domain/telegram_models.dart';
import '../../translation/application/translation_preferences.dart';

/// Network classes used by the media auto-download policy.
///
/// The platform adapter is deliberately kept outside this policy. Until a
/// platform reports a concrete class, [unknown] is fail-closed and never
/// starts an implicit download.
enum MediaAutoDownloadNetwork { wifi, cellular, other, offline, unknown }

enum MediaAutoDownloadDecision { allowed, disabled, overLimit, unavailable }

/// Pure, side-effect-free decision maker for implicit media downloads.
///
/// Manual downloads do not call this policy and therefore remain available
/// regardless of the user's automatic-download settings.
final class MediaAutoDownloadPolicy {
  const MediaAutoDownloadPolicy();

  MediaAutoDownloadDecision decide({
    required TranslationPreferencesSnapshot preferences,
    required MediaAutoDownloadNetwork network,
    required TelegramMediaAttachment attachment,
  }) {
    if (attachment.fileId == null ||
        attachment.localPath != null ||
        attachment.isDownloading ||
        attachment.fileSize == null ||
        attachment.fileSize! < 0) {
      return MediaAutoDownloadDecision.unavailable;
    }

    final enabled = switch (network) {
      MediaAutoDownloadNetwork.wifi => preferences.autoDownloadWifi,
      MediaAutoDownloadNetwork.cellular => preferences.autoDownloadCellular,
      MediaAutoDownloadNetwork.other ||
      MediaAutoDownloadNetwork.offline ||
      MediaAutoDownloadNetwork.unknown => false,
    };
    if (!enabled) return MediaAutoDownloadDecision.disabled;

    if (network == MediaAutoDownloadNetwork.wifi &&
        attachment.fileSize! >
            preferences.autoDownloadWifiLimitMb * 1024 * 1024) {
      return MediaAutoDownloadDecision.overLimit;
    }

    return MediaAutoDownloadDecision.allowed;
  }
}
