import 'dart:async';

import 'td_json_request_router.dart';

final class TdJsonEventReceiver {
  TdJsonEventReceiver(
    this._router, {
    this.pollInterval = const Duration(milliseconds: 20),
    this.maxBatchSize = 100,
  });

  final TdJsonRequestRouter _router;
  final Duration pollInterval;
  final int maxBatchSize;

  Timer? _timer;
  bool _pumping = false;

  bool get isRunning => _timer != null;

  void start() {
    if (_timer != null) {
      return;
    }
    if (pollInterval <= Duration.zero) {
      throw ArgumentError.value(
        pollInterval,
        'pollInterval',
        'must be positive',
      );
    }
    if (maxBatchSize <= 0) {
      throw ArgumentError.value(
        maxBatchSize,
        'maxBatchSize',
        'must be positive',
      );
    }
    _timer = Timer.periodic(pollInterval, (_) => pump());
  }

  int pump() {
    if (_pumping) {
      return 0;
    }
    _pumping = true;
    var routed = 0;
    try {
      while (routed < maxBatchSize && _router.routeNext()) {
        routed += 1;
      }
      return routed;
    } finally {
      _pumping = false;
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
