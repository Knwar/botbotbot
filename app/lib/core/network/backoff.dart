import 'dart:math';

/// Exponential backoff with full jitter: attempt n (from 0) waits a random
/// time in `[0, min(cap, base · 2ⁿ)]`. Used by the retry interceptor and the
/// SSE reconnect loop.
class Backoff {
  Backoff({
    this.base = const Duration(milliseconds: 500),
    this.cap = const Duration(seconds: 30),
    Random? random,
  }) : _random = random ?? Random();

  final Duration base;
  final Duration cap;
  final Random _random;

  /// The upper bound of the wait before retry [attempt] (from 0).
  Duration ceiling(int attempt) {
    final ms = base.inMilliseconds * pow(2, min(attempt, 30));
    return Duration(milliseconds: min(ms, cap.inMilliseconds).toInt());
  }

  /// The wait before retry [attempt] (from 0).
  Duration delay(int attempt) {
    final ceilingMs = ceiling(attempt).inMilliseconds;
    return Duration(milliseconds: _random.nextInt(ceilingMs + 1));
  }
}

final _secure = Random.secure();

/// A random (version 4) UUID, for correlation and idempotency keys.
String randomUuid([Random? random]) {
  final r = random ?? _secure;
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final hex = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
