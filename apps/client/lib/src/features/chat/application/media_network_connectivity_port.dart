import 'media_auto_download_policy.dart';

abstract interface class MediaNetworkConnectivity {
  Future<MediaAutoDownloadNetwork> current();

  Stream<MediaAutoDownloadNetwork> get changes;

  Future<void> close();
}
