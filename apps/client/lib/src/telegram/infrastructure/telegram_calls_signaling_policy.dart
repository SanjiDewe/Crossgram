import 'dart:collection';

/// Defensive limits for the externally supplied TDLib/native call signaling
/// path. These are transport limits, not tgcalls protocol semantics.
final class TelegramCallsSignalingPolicy {
  static const maxPayloadBytes = 64 * 1024;
  static const maxPendingMessages = 32;
  static const maxPendingBytes = 1024 * 1024;
  static const maxMessagesPerWindow = 64;
  static const rateWindow = Duration(seconds: 1);

  static const maxBase64Chars = ((maxPayloadBytes + 2) ~/ 3) * 4;

  static bool acceptsDecodedLength(int length) =>
      length >= 0 && length <= maxPayloadBytes;

  static bool acceptsEncodedLength(int length) =>
      length >= 0 && length <= maxBase64Chars;
}

final class TelegramCallsSignalingBudget {
  final Queue<List<int>> _pending = Queue<List<int>>();
  final Queue<DateTime> _receivedAt = Queue<DateTime>();
  int _pendingBytes = 0;

  int get pendingCount => _pending.length;
  int get pendingBytes => _pendingBytes;

  bool acceptRate(DateTime now) {
    while (_receivedAt.isNotEmpty &&
        now.difference(_receivedAt.first) >=
            TelegramCallsSignalingPolicy.rateWindow) {
      _receivedAt.removeFirst();
    }
    if (_receivedAt.length >=
        TelegramCallsSignalingPolicy.maxMessagesPerWindow) {
      return false;
    }
    _receivedAt.addLast(now);
    return true;
  }

  bool enqueue(List<int> data) {
    if (!TelegramCallsSignalingPolicy.acceptsDecodedLength(data.length) ||
        _pending.length >= TelegramCallsSignalingPolicy.maxPendingMessages ||
        _pendingBytes + data.length >
            TelegramCallsSignalingPolicy.maxPendingBytes) {
      return false;
    }
    final copy = List<int>.unmodifiable(data);
    _pending.addLast(copy);
    _pendingBytes += copy.length;
    return true;
  }

  List<int>? take() {
    if (_pending.isEmpty) return null;
    final data = _pending.removeFirst();
    _pendingBytes -= data.length;
    return data;
  }

  void clear() {
    _pending.clear();
    _pendingBytes = 0;
    _receivedAt.clear();
  }
}
