import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';

/// A bot's Routines: its Hermes scheduled jobs, paused and finished ones
/// included, ordered for the screen (active by next run, then paused, then
/// finished). Online only: a [RemoteError] is the screen's error state.
///
/// [RoutinesNotifier.setPaused] flips one in place, optimistically, and puts
/// it back when Hermes refuses.
class RoutinesNotifier extends AsyncNotifier<List<RoutineDto>> {
  RoutinesNotifier(this.botId);

  final String botId;

  @override
  Future<List<RoutineDto>> build() async {
    // Hermes adds routines on its own (asked for in chat, or by itself), so
    // a list kept alive by the Today screen goes stale: reload when the app
    // comes back to the foreground.
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(lifecycle.dispose);
    return sortRoutines(await ref.watch(gatewayProvider).listRoutines(botId));
  }

  /// Reloads from Hermes (pull to refresh); keeps the list on screen while it
  /// loads.
  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () async =>
          sortRoutines(await ref.read(gatewayProvider).listRoutines(botId)),
    );
  }

  /// Pauses or resumes [id]. Throws the [RemoteError] after restoring the
  /// old state, so the screen can say why.
  Future<void> setPaused(String id, {required bool paused}) async {
    final before = state.value;
    if (before == null) return;
    final i = before.indexWhere((r) => r.id == id);
    if (i < 0 || !before[i].canToggle || before[i].isPaused == paused) return;
    state = AsyncData([
      for (final r in before) r.id == id ? _withState(r, paused) : r,
    ]);
    final gateway = ref.read(gatewayProvider);
    try {
      final updated = paused
          ? await gateway.pauseRoutine(botId, id)
          : await gateway.resumeRoutine(botId, id);
      final now = state.value ?? before;
      state = AsyncData(
        sortRoutines([for (final r in now) r.id == id ? updated : r]),
      );
    } on RemoteError {
      state = AsyncData(before);
      rethrow;
    }
  }

  static RoutineDto _withState(RoutineDto r, bool paused) => RoutineDto(
    id: r.id,
    name: r.name,
    schedule: r.schedule,
    state: paused ? 'paused' : 'scheduled',
    enabled: !paused,
    nextRunAt: r.nextRunAt,
    lastRunAt: r.lastRunAt,
    lastStatus: r.lastStatus,
    lastError: r.lastError,
    pausedReason: paused ? null : r.pausedReason,
  );
}

final routinesProvider = AsyncNotifierProvider.autoDispose
    .family<RoutinesNotifier, List<RoutineDto>, String>(RoutinesNotifier.new);

/// Active routines first, soonest next run first; then paused; then finished;
/// by name within a group.
List<RoutineDto> sortRoutines(List<RoutineDto> routines) {
  int group(RoutineDto r) => r.isFinished ? 2 : (r.isPaused ? 1 : 0);
  return [...routines]..sort((a, b) {
    final g = group(a).compareTo(group(b));
    if (g != 0) return g;
    final an = a.nextRunAt, bn = b.nextRunAt;
    if (group(a) == 0 && an != null && bn != null) {
      final t = an.compareTo(bn);
      if (t != 0) return t;
    } else if (group(a) == 0 && (an == null) != (bn == null)) {
      return an == null ? 1 : -1;
    }
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
}
