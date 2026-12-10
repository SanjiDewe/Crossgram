import 'dart:async';

// Private fields keep the coordinator's dependencies immutable and hidden.
// ignore_for_file: prefer_initializing_formals

import '../../../telegram/application/telegram_media_port.dart';
import '../../../telegram/domain/telegram_models.dart';
import '../../translation/application/translation_preferences.dart';
import 'media_auto_download_policy.dart';
import 'media_network_connectivity_port.dart';

/// Starts at most one implicit download per file while it is visible.
///
/// A failed automatic download is not retried until the UI reports visibility
/// again. Manual download actions continue to bypass this coordinator.
final class MediaAutoDownloadCoordinator {
  MediaAutoDownloadCoordinator({
    required TelegramMediaPort media,
    required TranslationPreferences preferences,
    required MediaNetworkConnectivity network,
    MediaAutoDownloadPolicy policy = const MediaAutoDownloadPolicy(),
  }) : _media = media,
       _preferences = preferences,
       _network = network,
       _policy = policy;

  final TelegramMediaPort _media;
  final TranslationPreferences _preferences;
  final MediaNetworkConnectivity _network;
  final MediaAutoDownloadPolicy _policy;
  final Set<int> _inFlight = <int>{};

  Future<void> downloadIfEligible(TelegramMediaAttachment attachment) async {
    final fileId = attachment.fileId;
    if (fileId == null || _inFlight.contains(fileId)) return;
    final decision = _policy.decide(
      preferences: _preferences.snapshot(),
      network: await _network.current(),
      attachment: attachment,
    );
    if (decision != MediaAutoDownloadDecision.allowed) return;

    _inFlight.add(fileId);
    try {
      final thumbnail = attachment.thumbnailFileId;
      if (thumbnail != null && thumbnail != fileId) {
        try {
          await _media.downloadFile(thumbnail);
        } on Object {
          // A thumbnail is optional; continue with the primary media.
        }
      }
      await _media.downloadFile(fileId);
    } on Object {
      // The next visibility event can retry; no hidden retry loop is created.
    } finally {
      _inFlight.remove(fileId);
    }
  }
}
