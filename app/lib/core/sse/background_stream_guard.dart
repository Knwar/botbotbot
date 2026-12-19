import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sse_client.dart';

/// Something that holds a connection open and closes it while the app is in
/// the background (a Hermes `/api/ws` socket).
abstract interface class BackgroundPausable {
  void pause();
  void resume();
}

/// Holds no socket in the background (spec §8): pauses every registered
/// [SseClient] and [BackgroundPausable] when the app goes to `paused`, and
/// resumes them (an SSE client from its last event ID) when it comes back to
/// `resumed`.
class BackgroundStreamGuard {
  final _clients = <SseClient>{};
  final _pausables = <BackgroundPausable>{};
  bool _inBackground = false;
  AppLifecycleListener? _listener;

  /// Starts following the app's lifecycle. Needs a [WidgetsBinding].
  void attach() {
    _listener ??= AppLifecycleListener(onStateChange: handle);
  }

  /// Tracks [client] until it closes. Registered while in the background, it
  /// is paused at once.
  void register(SseClient client) {
    _clients.add(client);
    if (_inBackground) client.pause();
    client.states.listen(null, onDone: () => _clients.remove(client));
  }

  void unregister(SseClient client) => _clients.remove(client);

  /// Tracks [p] until [unregisterPausable]. Registered while in the
  /// background, it is paused at once.
  void registerPausable(BackgroundPausable p) {
    _pausables.add(p);
    if (_inBackground) p.pause();
  }

  void unregisterPausable(BackgroundPausable p) => _pausables.remove(p);

  /// Whether the app is in the background now.
  bool get inBackground => _inBackground;

  void handle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _inBackground = true;
        for (final c in _clients.toList()) {
          c.pause();
        }
        for (final p in _pausables.toList()) {
          p.pause();
        }
      case AppLifecycleState.resumed:
        _inBackground = false;
        for (final c in _clients.toList()) {
          c.resume();
        }
        for (final p in _pausables.toList()) {
          p.resume();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      // Transitional; the stream stays as it is.
    }
  }

  void dispose() {
    _listener?.dispose();
    _listener = null;
    _clients.clear();
    _pausables.clear();
  }
}

final backgroundStreamGuardProvider = Provider<BackgroundStreamGuard>((ref) {
  final guard = BackgroundStreamGuard()..attach();
  ref.onDispose(guard.dispose);
  return guard;
});
