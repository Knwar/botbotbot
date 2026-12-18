import 'dart:io' show Platform;

import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';
import '../../bots/application/bots_providers.dart';

/// Which task: its bot and its id.
typedef TaskKey = ({String botId, String taskId});

/// One task (`GET /bots/{id}/tasks/{jid}`).
final taskProvider = FutureProvider.family<api.Task, TaskKey>(
  (ref, k) => manage(
    () => ref.watch(apiClientProvider).getTask(id: k.botId, jid: k.taskId),
  ),
);

/// A task's runs, newest first (`GET .../runs`): its thread.
final taskRunsProvider = FutureProvider.family<List<api.TaskRun>, TaskKey>(
  (ref, k) => manage(
    () => ref
        .watch(apiClientProvider)
        .listTaskRuns(id: k.botId, jid: k.taskId, limit: 50),
  ),
);

/// The providers and their models, for a task's model picker (`GET /models`).
final taskModelsProvider = FutureProvider<api.Models>(
  (ref) => manage(() => ref.watch(apiClientProvider).getModels()),
);

/// The phone's IANA time zone when the platform tells it (the `TZ`
/// variable on desktops); null otherwise, and the task then runs in the
/// machine's zone.
final deviceTimeZoneProvider = Provider<String?>((ref) {
  bool iana(String? z) => z != null && z.contains('/');
  final tz = Platform.environment['TZ']?.replaceFirst(RegExp('^:'), '');
  if (iana(tz)) return tz;
  final name = DateTime.now().timeZoneName;
  return iana(name) ? name : null;
});

/// Reloads everything that shows tasks, after a change to [k].
void refreshTasks(WidgetRef ref, TaskKey k) {
  ref.invalidate(taskProvider(k));
  ref.invalidate(taskRunsProvider(k));
  ref.invalidate(tasksProvider(k.botId));
  ref.invalidate(tasksProvider(null));
  ref.invalidate(activityProvider);
}
