import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;

  setUp(() async => h = await Harness.start());
  tearDown(() => h.dispose());

  Future<List<RunStep>> steps(String runId) =>
      (h.db.select(h.db.runSteps)
            ..where((s) => s.runId.equals(runId))
            ..orderBy([(s) => OrderingTerm.asc(s.seq)]))
          .get();

  Future<Run> theRun() async => (await h.db.select(h.db.runs).get()).single;

  test('429 on run creation shows busy, queued, then succeeds', () async {
    h.mock.busyRunCreates = 1;
    h.mock.busyRetryAfter = 1;
    final placeholder = await h.engine.runs.startTask(
      botId: 'default',
      sessionId: 'sess-1',
      input: 'summarise my week',
    );
    await h.engine.connect();

    // Busy, queued: the placeholder stays, and the queued create is "busy".
    await Harness.until(() async {
      final q = await h.engine.outbox.queuedKind(OutboxKind.runCreate);
      return q.length == 1 && q.single.state == OutboxState.busy;
    }, reason: 'the create to be marked busy');
    final held = (await h.engine.outbox.queuedKind(OutboxKind.runCreate))
        .single;
    expect(localRunId(held.idempotencyKey), placeholder);
    expect((await theRun()).runId, placeholder);
    expect(h.mock.runInputs, isEmpty);

    // Then the retry after Retry-After succeeds and the run goes on.
    await Harness.until(() async {
      final runs = await h.db.select(h.db.runs).get();
      return runs.length == 1 && runs.single.status == RunStatus.completed;
    }, reason: 'the run to be created and to complete');
    expect(h.mock.runInputs, {'r1': 'summarise my week'});
    expect(await h.engine.outbox.queuedKind(OutboxKind.runCreate), isEmpty);

    // Both attempts carried the same key and the main session's ID.
    final posts = h.mock.requests
        .where((r) => r.method == 'POST' && r.path.endsWith('/v1/runs'))
        .toList();
    expect(posts.length, 2);
    expect(posts[0].idempotencyKey, isNotNull);
    expect(posts[1].idempotencyKey, posts[0].idempotencyKey);
    expect(
      posts.every((r) => r.headers['x-hermes-session-id'] == 'sess-1'),
      isTrue,
    );
    expect((await steps('r1')).length, 6);
  });

  test('Stop reaches the server for a running run', () async {
    h.mock
      ..dropRunStreamAfter = 2
      ..holdRunStream = true;
    await h.engine.runs.startTask(
      botId: 'default',
      sessionId: null,
      input: 'long job',
    );
    await h.engine.connect();
    await Harness.until(
      () async => (await steps('r1')).length == 2,
      reason: 'two live steps',
    );
    expect((await theRun()).status, RunStatus.running);

    await h.engine.runs.stop('r1');
    await Harness.until(
      () async => h.mock.stoppedRuns.contains('r1'),
      reason: 'the stop to reach the server',
    );
    await Harness.until(
      () async => (await h.engine.outbox.queuedKind(OutboxKind.stop)).isEmpty,
      reason: 'the stop to leave the outbox',
    );

    // A relaunch reconciles to the server's truth.
    await h.engine.disconnect();
    final again = SyncEngine(
      db: h.db,
      gateway: h.gateway,
      serverId: harnessServerId,
    );
    addTearDown(again.disconnect);
    await again.connect();
    await Harness.until(
      () async => (await theRun()).status == RunStatus.stopped,
      reason: 'the run to show stopped',
    );
  });

  test('after a relaunch and a companion restart, the snapshot adds no '
      'duplicate steps', () async {
    // Before the app was killed it had steps 1-3 of run r1.
    final dto = await h.gateway.createRun(
      botId: 'default',
      sessionId: null,
      input: 'job',
      idempotencyKey: 'k1',
    );
    await h.engine.runs.insertRemote(dto, botId: 'default');
    for (final (seq, name) in [
      (1, 'run.started'),
      (2, 'tool.started'),
      (3, 'tool.completed'),
    ]) {
      await h.engine.runs.applyStreamEvent(
        'r1',
        RunEventMessage(seq, event: name, data: {'label': 'step $seq'}),
      );
    }
    expect((await theRun()).lastEventId, 3);

    // The companion restarted: its ring is empty, numbering carries on from 3.
    h.mock.restartCompanion({'r1': 3});

    // Relaunch: a new engine over the same database.
    final relaunched = SyncEngine(
      db: h.db,
      gateway: h.gateway,
      serverId: harnessServerId,
    );
    addTearDown(relaunched.disconnect);
    await relaunched.connect();
    await Harness.until(
      () async => (await theRun()).status == RunStatus.completed,
      reason: 'the run to complete',
    );

    // Reattached from the stored ID, and the companion answered with a
    // snapshot rather than a replay.
    expect(h.mock.runStreamRequests.first.lastEventId, '3');
    final run = await theRun();
    expect(run.stepsTruncated, isTrue);
    expect(run.lastEventId, 7);

    // Steps 1-3 kept, 5-7 added once each (4 is a delta, not a step); the
    // snapshot is not a step.
    final seqs = (await steps('r1')).map((s) => s.seq).toList();
    expect(seqs, [1, 2, 3, 5, 6, 7]);
  });
}
