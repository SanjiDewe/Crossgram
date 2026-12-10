import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../application/media_auto_download_policy.dart';
import '../application/media_network_connectivity_port.dart';

/// Connectivity adapter shared by desktop and mobile Flutter targets.
///
/// `connectivity_plus` reports transport availability, not internet
/// reachability. The auto-download coordinator therefore still treats
/// download errors as normal and never retries implicitly in a tight loop.
final class ConnectivityPlusMediaNetwork implements MediaNetworkConnectivity {
  ConnectivityPlusMediaNetwork({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<MediaAutoDownloadNetwork>? _subscription;
  final StreamController<MediaAutoDownloadNetwork> _changes =
      StreamController<MediaAutoDownloadNetwork>.broadcast();

  @override
  Future<MediaAutoDownloadNetwork> current() async {
    final results = await _connectivity.checkConnectivity();
    return _map(results);
  }

  @override
  Stream<MediaAutoDownloadNetwork> get changes {
    _subscription ??= _connectivity.onConnectivityChanged
        .map(_map)
        .distinct()
        .listen(_changes.add);
    return _changes.stream;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    await _changes.close();
  }

  static MediaAutoDownloadNetwork _map(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.none) || results.isEmpty) {
      return MediaAutoDownloadNetwork.offline;
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return MediaAutoDownloadNetwork.cellular;
    }
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return MediaAutoDownloadNetwork.wifi;
    }
    return MediaAutoDownloadNetwork.other;
  }
}
