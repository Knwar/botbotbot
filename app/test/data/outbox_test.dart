import 'dart:math';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  late AppDatabase db;
  late FakeGateway gateway;
  late FakeClock clock;
  late SyncEngine engine;
  var authLost = 0;

  const policy = RetryPolicy(
    base: Duration(seconds: 2),
    cap: Duration(minutes: 5),
    maxAttempts: 3,
  );

  setUp(() async {
    db = memoryDatabase();
    gateway = FakeGateway();
    clock = FakeClock();
    authLost = 0;
    engine = SyncEngine(
      db: db,
      gateway: gateway,
      serverId: 's1',
      policy: policy,
      clock: clock.call,
      random: Random(1),
      onAuthLost: () => authLost++,
    );
    await engine.servers.addServer('s1', 'https://c.example.ts.net');
  });

  tearDown(() async {
    await engine.disconnect();
    await db.close();
  });

  Future<String> send(String text) => engine.messages.send(
    serverId: 's1',
    botId: 'default',
    sessionId: 'main',
    content: text,
  );

  /// The user's own messages (a chat turn also stores the bot's reply).
  Future<List<Message>> messages() async => (await db.select(db.messages).get())
      .where((m) => m.role == 'user')
      .toList();
  Future<List<OutboxEntry>> queue() => db.select(db.outbox).get();

  Future<void> drainOnline() async {
    engine.online = true;
    await engine.drain();
  }

  group('optimistic writes', () {
    test('a message shows as sending at once, before any network', () async {
      await send('hello');
      final m = (await messages()).single;
      expect(m.status, MessageStatus.sending);
      expect((await queue()).single.kind, OutboxKind.message);
      expect(gateway.calls, isEmpty);
    });

    test('a task shows a placeholder run at once', () async {
      final id = await engine.runs.startTask(
        botId: 'default',
        sessionId: 'main',
        input: 'research',
      );
      expect(isLocalRunId(id), isTrue);
      expect((await engine.runs.run(id))!.status, RunStatus.running);
    });

    test('resolving marks the item resolved before the call', () async {
      await engine.inbox.mergePending([item('i1')]);
      await engine.inbox.resolve('i1', {'choice': 'once'});
      expect((await engine.inbox.item('i1'))!.status, InboxStatus.resolved);
      expect(gateway.calls, isEmpty);
    });
  });

  group('ordering', () {
    test('offline sends nothing; back online replays in order', () async {
      await send('one');
      final task = await engine.runs.startTask(
        botId: 'default',
        sessionId: 'main',
        input: 'two',
      );
      await send('three');

      await engine.drain(); // offline
      expect(gateway.calls, isEmpty);

      await drainOnline();
      expect(gateway.calls, ['message:one', 'run:two', 'message:three']);
      expect(await queue(), isEmpty);
      expect((await messages()).map((m) => m.status), everyElement('sent'));
      // The placeholder became the real run.
      expect(await engine.runs.run(task), isNull);
      expect((await engine.runs.run('run_1'))!.status, RunStatus.running);
    });

    test(
      'an offline error stops the queue without counting an attempt',
      () async {
        await send('one');
        await send('two');
        gateway.failNext('message', [const OfflineError()]);
        await drainOnline();
        expect(gateway.calls, ['message:one']);
        expect((await queue()).first.attempts, 0);
        await engine.drain();
        expect(gateway.calls, ['message:one', 'message:one', 'message:two']);
      },
    );

    test('a failing head blocks later entries until it is sent', () async {
      await send('one');
      await send('two');
      gateway.failNext('message', [const TransientError()]);

      await drainOnline();
      expect(gateway.calls, ['message:one']);
      final head = (await queue()).first;
      expect(head.state, OutboxState.pending);
      expect(head.attempts, 1);

      // Not due yet: nothing is sent.
      await engine.drain();
      expect(gateway.calls, ['message:one']);

      clock.advance(const Duration(seconds: 3));
      await engine.drain();
      expect(gateway.calls, ['message:one', 'message:one', 'message:two']);
    });

    group('answers lane', () {
      test(
        'answers go first and do not wait behind a run held on busy',
        () async {
          await engine.runs.startTask(
            botId: 'default',
            sessionId: 'main',
            input: 'task',
          );
          await send('after');
          await engine.inbox.mergePending([item('i1'), item('i2')]);
          await engine.inbox.resolve('i1', {'choice': 'once'});
          gateway.failNext('run', [const BusyError(Duration(seconds: 30))]);

          await drainOnline();
          // Answers were queued last but go first; the busy run holds only
          // the conversation lane.
          expect(gateway.calls, ['resolve:i1', 'run:task']);
          expect((await queue()).map((e) => e.kind), [
            OutboxKind.runCreate,
            OutboxKind.message,
          ]);

          // A new answer while the run is still busy is sent at once.
          await engine.inbox.resolve('i2', {'choice': 'deny'});
          await engine.drain();
          expect(gateway.calls, ['resolve:i1', 'run:task', 'resolve:i2']);

          // Messages and runs stay strictly in order among themselves.
          clock.advance(const Duration(seconds: 30));
          await engine.drain();
          expect(gateway.calls.skip(3), ['run:task', 'message:after']);
          expect(await queue(), isEmpty);
        },
      );

      test(
        'answers keep their own order, with head-of-line blocking',
        () async {
          await engine.inbox.mergePending([item('i1'), item('i2')]);
          await engine.inbox.resolve('i1', {'choice': 'once'});
          await engine.inbox.resolve('i2', {'choice': 'once'});
          await send('hi');
          gateway.failNext('resolve', [const TransientError()]);

          await drainOnline();
          // i1 backs off and holds i2; the conversation lane is not held.
          expect(gateway.calls, ['resolve:i1', 'message:hi']);

          clock.advance(const Duration(seconds: 3));
          await engine.drain();
          expect(gateway.calls.skip(2), ['resolve:i1', 'resolve:i2']);
        },
      );

      test('offline stops both lanes', () async {
        await send('hi');
        await engine.inbox.mergePending([item('i1')]);
        await engine.inbox.resolve('i1', {'choice': 'once'});
        gateway.failNext('resolve', [const OfflineError()]);
        await drainOnline();
        expect(gateway.calls, ['resolve:i1']);
        expect(await queue(), hasLength(2));
      });
    });

    test('the idempotency key is the same on every attempt', () async {
      await engine.runs.startTask(
        botId: 'default',
        sessionId: null,
        input: 'task',
      );
      gateway.failNext('run', [const TransientError()]);
      await drainOnline();
      clock.advance(const Duration(minutes: 1));
      await engine.drain();
      expect(gateway.idempotencyKeys, hasLength(2));
      expect(gateway.idempotencyKeys.toSet(), hasLength(1));
    });
  });

  group('retry rules', () {
    test('busy waits exactly Retry-After and never gives up', () async {
      await engine.runs.startTask(
        botId: 'default',
        sessionId: 'main',
        input: 'task',
      );
      await send('after');

      for (var i = 0; i < policy.maxAttempts + 2; i++) {
        gateway.failNext('run', [const BusyError(Duration(seconds: 30))]);
        await drainOnline();
        final head = (await queue()).first;
        expect(head.state, OutboxState.busy, reason: '"busy, queued"');
        expect(
          head.nextAttemptAt!.isAtSameMomentAs(
            clock.now.add(const Duration(seconds: 30)),
          ),
          isTrue,
        );

        clock.advance(const Duration(seconds: 29));
        await engine.drain();
        clock.advance(const Duration(seconds: 1));
      }
      expect(gateway.calls.where((c) => c == 'message:after'), isEmpty);

      await engine.drain();
      expect(gateway.calls.last, 'message:after');
      expect(await queue(), isEmpty);
    });

    test(
      'transient failures back off, then fail and let the queue move on',
      () async {
        await send('doomed');
        await send('next');
        gateway.failNext('message', [
          const TransientError(),
          const TransientError(),
          const TransientError(),
        ]);

        for (var i = 0; i < policy.maxAttempts; i++) {
          await drainOnline();
          clock.advance(policy.cap);
        }
        final ms = {for (final m in await messages()) m.content: m.status};
        expect(ms['doomed'], MessageStatus.failed);
        expect(ms['next'], MessageStatus.sent);
        expect((await queue()).single.state, OutboxState.failed);
      },
    );

    test('busy replies do not count toward maxAttempts', () async {
      await send('m');
      gateway.failNext('message', [
        for (var i = 0; i < policy.maxAttempts; i++)
          const BusyError(Duration(seconds: 1)),
        const TransientError(),
      ]);
      for (var i = 0; i < policy.maxAttempts + 1; i++) {
        await drainOnline();
        clock.advance(const Duration(seconds: 1));
      }
      final head = (await queue()).single;
      expect(head.state, OutboxState.pending);
      expect(head.attempts, 1);
      // The first transient failure backs off from base (2 s, jittered to
      // 1–2 s), not from attempt maxAttempts + 1. The clock was advanced 1 s
      // since that failure.
      final wait = head.nextAttemptAt!.difference(clock.now);
      expect(wait, lessThanOrEqualTo(const Duration(seconds: 1)));

      clock.advance(const Duration(seconds: 1));
      await engine.drain();
      expect(await queue(), isEmpty);
      expect((await messages()).single.status, MessageStatus.sent);
    });

    test('backoff doubles from the base, is capped, and is jittered', () {
      final r = Random(7);
      for (var attempt = 1; attempt <= 12; attempt++) {
        final full = min(2000 * pow(2, attempt - 1), 300000);
        final d = policy.backoff(attempt, r).inMilliseconds;
        expect(d, inInclusiveRange(full / 2, full));
      }
    });

    test('a refusal fails the entry at once and the queue moves on', () async {
      await send('refused');
      await send('fine');
      gateway.failNext('message', [const RejectedError('bad_request')]);
      await drainOnline();
      expect(gateway.calls, ['message:refused', 'message:fine']);
      final ms = {for (final m in await messages()) m.content: m.status};
      expect(ms, {'refused': 'failed', 'fine': 'sent'});
    });

    test('a failed message retried goes to the end of the queue', () async {
      final a = await send('a');
      gateway.failNext('message', [const RejectedError('bad_request')]);
      await drainOnline();
      await send('b');
      engine.online = false;
      await engine.messages.retry(a);
      expect(
        (await messages()).firstWhere((m) => m.localId == a).status,
        MessageStatus.sending,
      );
      await drainOnline();
      expect(gateway.calls, ['message:a', 'message:b', 'message:a']);
    });

    test('auth lost stops the queue and keeps the entries', () async {
      await send('one');
      await send('two');
      gateway.failNext('message', [const AuthError(revoked: true)]);
      await drainOnline();
      expect(authLost, 1);
      expect(engine.online, isFalse);
      expect(await queue(), hasLength(2));
    });

    group('resolve refusals settle the item', () {
      for (final (code, status) in [
        ('already_resolved', InboxStatus.resolved),
        ('expired', InboxStatus.expired),
        ('unanswerable', InboxStatus.unanswerable),
        ('bad_request', InboxStatus.pending),
      ]) {
        test('$code → $status', () async {
          await engine.inbox.mergePending([item('i1')]);
          await engine.inbox.resolve('i1', {'choice': 'once'});
          gateway.failNext('resolve', [RejectedError(code)]);
          await drainOnline();
          expect((await engine.inbox.item('i1'))!.status, status);
        });
      }
    });

    test('a failed task marks its placeholder run failed', () async {
      final id = await engine.runs.startTask(
        botId: 'default',
        sessionId: null,
        input: 'task',
      );
      gateway.failNext('run', [const RejectedError('max_concurrent_runs')]);
      await drainOnline();
      expect((await engine.runs.run(id))!.status, RunStatus.failed);
    });
  });

  group('transport choice (chatTransport)', () {
    Future<void> setTransport(String t) async {
      gateway.capabilities = CapabilitiesDto(
        apiVersion: 1,
        companionVersion: '1.0.0',
        chatTransport: t,
      );
      await engine.servers.applyCapabilities(
        's1',
        await gateway.getCapabilities(),
      );
    }

    for (final t in [
      ChatTransport.chatStream,
      ChatTransport.chatStreamDegraded,
    ]) {
      test('$t sends a chat-stream turn', () async {
        await setTransport(t);
        await send('hi');
        expect((await queue()).single.kind, OutboxKind.message);
      });
    }

    test('runs sends the message as a run and links it', () async {
      await setTransport(ChatTransport.runs);
      final id = await send('hi');
      final e = (await queue()).single;
      expect(e.kind, OutboxKind.runCreate);
      expect(decodePayload(e)['isChatTurn'], isTrue);

      await drainOnline();
      final m = (await messages()).single;
      expect(m.localId, id);
      expect(m.status, MessageStatus.sent);
      expect(m.runId, 'run_1');
      final run = (await engine.runs.run('run_1'))!;
      expect(run.isChatTurn, isTrue);
    });
  });

  test('stop is queued and shows as stopping until sent', () async {
    await engine.runs.insertRemote(
      const RunDto(runId: 'r1', status: 'running'),
      botId: 'default',
    );
    await engine.runs.stop('r1');
    expect(await engine.runs.watchStopping().first, {'r1'});
    await drainOnline();
    expect(gateway.calls, ['stop:r1']);
    expect(await engine.runs.watchStopping().first, isEmpty);
  });
}
