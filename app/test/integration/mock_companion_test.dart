import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/harness.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;

  setUp(() async => h = await Harness.start());
  tearDown(() => h.dispose());

  test('connect reads capabilities from the mock through real dio', () async {
    await h.engine.connect();
    final server = await h.engine.servers.server(harnessServerId);
    expect(server?.chatTransport, 'chat_stream');
    expect(server?.apiVersion, 1);
    expect(h.mock.requests.first.headers['authorization'], 'Bearer bbb_mock');
  });

  test('run stream reconnects mid-run with Last-Event-ID', () async {
    h.mock.dropRunStreamAfter = 3;
    final placeholder = await h.engine.runs.startTask(
      botId: 'default',
      sessionId: null,
      input: 'list files',
    );
    await h.engine.connect();

    await Harness.until(() async {
      final runs = await h.db.select(h.db.runs).get();
      return runs.any((r) => r.status == RunStatus.completed);
    }, reason: 'run to complete');

    final run = (await h.db.select(h.db.runs).get()).single;
    expect(run.runId, 'r1');
    expect(run.runId, isNot(placeholder));
    expect(h.mock.runInputs, {'r1': 'list files'});

    // First connection had no Last-Event-ID; the second resumed after seq 3.
    final streams = h.mock.runStreamRequests;
    expect(streams.length, greaterThanOrEqualTo(2));
    expect(streams.first.lastEventId, isNull);
    expect(streams[1].lastEventId, '3');

    // Every fixture event stored once, in order, none duplicated by the replay.
    final steps = await (h.db.select(
      h.db.runSteps,
    )..orderBy([(s) => OrderingTerm.asc(s.seq)])).get();
    final seqs = steps.map((s) => s.seq).toList();
    expect(seqs.toSet().length, seqs.length);
    expect(seqs.any((s) => s <= 3), isTrue);
    expect(seqs.any((s) => s > 3), isTrue);
    expect(run.lastEventId, 7);
  });

  test('offline sends replay from the outbox in order', () async {
    await h.engine.connect(); // learns chatTransport, then goes offline
    await h.engine.disconnect();
    await h.mock.stop();

    final texts = ['one', 'two', 'three'];
    for (final t in texts) {
      await h.engine.messages.send(
        serverId: harnessServerId,
        botId: 'default',
        sessionId: 's1',
        content: t,
      );
    }
    await h.engine.connect(); // offline: nothing is sent, nothing is lost
    expect(h.mock.chatTurns, isEmpty);
    expect(await h.engine.outbox.queuedKind('message'), hasLength(3));
    var msgs = await h.db.select(h.db.messages).get();
    expect(msgs.map((m) => m.status).toSet(), {MessageStatus.sending});

    await h.engine.disconnect();
    await h.mock.start();
    await h.engine.connect();

    await Harness.until(
      () async => (await h.engine.outbox.queuedKind('message')).isEmpty,
      reason: 'outbox to drain',
    );
    expect(h.mock.chatTurns.map((t) => t.message), texts);
    expect(h.mock.chatTurns.map((t) => t.sessionId).toSet(), {'s1'});
    expect(h.mock.chatTurns.map((t) => t.key).toSet().length, 3);
    msgs = (await h.db.select(h.db.messages).get())
        .where((m) => m.role == 'user')
        .toList();
    expect(msgs.map((m) => m.status).toSet(), {MessageStatus.sent});
  });
}
