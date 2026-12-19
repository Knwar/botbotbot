import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/device_session.dart';
import 'db/app_database.dart';
import 'remote/providers.dart';
import 'repositories/runs_repository.dart';
import 'sync/machine_data.dart';
import 'sync/outbox.dart';
import 'sync/sync_engine.dart';

/// The app database. `bootstrap` opens it and overrides this; tests override
/// it with an in-memory one.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('appDatabaseProvider was not overridden.'),
);

/// Orders the database's hand-over between machines' sync engines.
final machineDataGateProvider = Provider<MachineDataGate>(
  (ref) => MachineDataGate(ref.watch(appDatabaseProvider)),
);

/// The sync engine for the paired server: reconciles and follows streams
/// while the provider is alive, and drains the outbox. Streams are paused in
/// the background by the gateway's guard.
final syncEngineProvider = Provider<SyncEngine>((ref) {
  final url = ref.watch(serverUrlProvider).value;
  if (url == null) throw StateError('No machine yet: no Hermes address.');
  final session = ref.read(deviceSessionProvider);
  final gate = ref.watch(machineDataGateProvider);
  final engine = SyncEngine(
    db: ref.watch(appDatabaseProvider),
    gateway: ref.watch(gatewayProvider),
    serverId: url,
    onAuthLost: () => session.authLost(server: url).ignore(),
    ready: gate.adopt(url),
  );
  ref.onDispose(() => gate.stopping(engine.disconnect()));
  unawaited(
    engine.ready
        .then((_) => engine.servers.addServer(url, url))
        .then((_) => engine.connect())
        .onError((_, _) {
          // Offline at launch: the engine connects again when the user retries.
        }),
  );
  return engine;
});

/// Starts the sync engine once the phone is paired (nothing else reads it
/// until a screen needs data). The app watches this at its root.
final syncStartProvider = Provider<void>((ref) {
  if (ref.watch(serverUrlProvider).value == null) return;
  ref.watch(syncEngineProvider);
});

final runsRepositoryProvider = Provider<RunsRepository>(
  (ref) => ref.watch(syncEngineProvider).runs,
);

/// Task runs of a bot, newest first (chat turns are not listed).
final botRunsProvider = StreamProvider.family<List<Run>, String>(
  (ref, botId) => ref.watch(runsRepositoryProvider).watchRuns(botId),
);

final runStepsProvider = StreamProvider.family<List<RunStep>, String>(
  (ref, runId) => ref.watch(runsRepositoryProvider).watchSteps(runId),
);

/// Runs with a Stop still queued (the card says "Stopping...").
final stoppingRunsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(runsRepositoryProvider).watchStopping(),
);

/// Placeholder IDs of runs whose creation the server answered busy:
/// "busy, queued" until it accepts them.
final busyRunIdsProvider = StreamProvider<Set<String>>((ref) {
  final outbox = ref.watch(syncEngineProvider).outbox;
  return outbox
      .watchQueuedKind(OutboxKind.runCreate)
      .map(
        (es) => {
          for (final e in es)
            if (e.state == OutboxState.busy) localRunId(e.idempotencyKey),
        },
      );
});
