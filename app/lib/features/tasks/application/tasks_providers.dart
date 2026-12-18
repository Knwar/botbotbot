import 'dart:io' show Platform;

import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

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

/// The phone's IANA time zone ("Europe/Paris"), from the platform
/// (`flutter_timezone`); null while it is read or when the platform has none.
final platformTimeZoneProvider = FutureProvider<String?>((ref) async {
  try {
    final zone = (await FlutterTimezone.getLocalTimezone()).identifier;
    return zone.contains('/') ? zone : null;
  } on Object {
    return null;
  }
});

/// The zone a new task runs in: the phone's (from the platform, else `TZ` or
/// an IANA `timeZoneName` on desktops). Null means the machine's own zone.
final deviceTimeZoneProvider = Provider<String?>((ref) {
  final platform = ref.watch(platformTimeZoneProvider).value;
  if (platform != null) return platform;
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
