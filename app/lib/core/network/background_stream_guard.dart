import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Something that holds a connection open and closes it while the app is in
/// the background (a Hermes `/api/ws` socket).
abstract interface class BackgroundPausable {
  void pause();
  void resume();
}

/// Holds no socket in the background (spec §8): pauses every registered
/// [BackgroundPausable] when the app goes to `paused`, and resumes them when
/// it comes back to `resumed`.
class BackgroundStreamGuard {
  final _pausables = <BackgroundPausable>{};
  bool _inBackground = false;
  AppLifecycleListener? _listener;

  /// Starts following the app's lifecycle. Needs a [WidgetsBinding].
  void attach() {
    _listener ??= AppLifecycleListener(onStateChange: handle);
  }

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
        for (final p in _pausables.toList()) {
          p.pause();
        }
      case AppLifecycleState.resumed:
        _inBackground = false;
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
    _pausables.clear();
  }
}

final backgroundStreamGuardProvider = Provider<BackgroundStreamGuard>((ref) {
  final guard = BackgroundStreamGuard()..attach();
  ref.onDispose(guard.dispose);
  return guard;
});
