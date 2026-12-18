import 'dart:async';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  late AppDatabase db;
  late FakeGateway gateway;
  late FakeClock clock;
  late SyncEngine engine;
  var authLost = 0;

  setUp(() async {
    db = memoryDatabase();
    gateway = FakeGateway();
    clock = FakeClock();
    authLost = 0;
    engine = SyncEngine(
      db: db,
      gateway: gateway,
      serverId: 's1',
      clock: clock.call,
      onAuthLost: () => authLost++,
    );
    await engine.servers.addServer('s1', 'https://c.example.ts.net');
  });

  tearDown(() async {
    await engine.disconnect();
    await db.close();
  });

  Future<void> addRun(String id, String status, {int? lastEventId}) async {
    await engine.runs.insertRemote(
      RunDto(runId: id, status: status),
      botId: 'default',
    );
    if (lastEventId != null) {
      await engine.runs.applyStreamEvent(
        id,
        RunEventMessage(lastEventId, event: 'tool.started'),
      );
    }
  }

  Future<List<RunStep>> steps(String runId) =>
      engine.runs.watchSteps(runId).first;

  group('reconcile steps, in order', () {
    test('capabilities, inbox, runs, run streams, then /events', () async {
      gateway.capabilities = const CapabilitiesDto(
        apiVersion: 1,
        companionVersion: '1.2.0',
        chatTransport: ChatTransport.runs,
        ntfyUrl: 'https://ntfy.example.ts.net:8443',
      );
      gateway.inbox = [item('i1', runId: 'r1')];
      await addRun('r1', 'running', lastEventId: 7);
      await addRun('r2', 'completed');
      gateway.runs['r1'] = const RunDto(runId: 'r1', status: 'waiting');
      await engine.settings.setLastSeq('s1', 41);

      engine.online = true;
      await engine.reconcile();

      expect(gateway.calls, [
        'capabilities',
        'inbox',
        'messages:0',
        'getRun:r1', // r2 is terminal: not fetched
        'runEvents:r1@7',
        'events@41',
      ]);
      final server = (await engine.servers.server('s1'))!;
      expect(server.chatTransport, ChatTransport.runs);
      expect(server.companionVersion, '1.2.0');
      expect((await engine.inbox.item('i1'))!.status, InboxStatus.pending);
      expect((await engine.runs.run('r1'))!.status, RunStatus.waiting);
    });

    test('a run the server no longer knows becomes lost', () async {
      await addRun('gone', 'running');
      engine.online = true;
      await engine.reconcile();
      expect((await engine.runs.run('gone'))!.status, RunStatus.lost);
      expect(gateway.calls, isNot(contains('runEvents:gone@null')));
    });

    test(
      'a run that fails to fetch is kept and reconcile still follows streams',
      () async {
        await addRun('r1', 'running', lastEventId: 3);
        await addRun('r2', 'running');
        gateway.runs['r2'] = const RunDto(runId: 'r2', status: 'waiting');
        await engine.settings.setLastSeq('s1', 9);
        gateway.failNext('getRun', [const TransientError()]);

        engine.online = true;
        await engine.reconcile();

        expect(gateway.calls, [
          'capabilities',
          'inbox',
          'messages:0',
          'getRun:r1', // 502: left as stored
          'getRun:r2',
          'runEvents:r1@3',
          'runEvents:r2@null',
          'events@9',
        ]);
        expect((await engine.runs.run('r1'))!.status, RunStatus.running);
        expect((await engine.runs.run('r2'))!.status, RunStatus.waiting);
        expect(gateway.eventsSubscriptions, 1);
      },
    );

    test('offline while fetching runs stops reconcile', () async {
      await addRun('r1', 'running');
      gateway.failNext('getRun', [const OfflineError()]);
      engine.online = true;
      await expectLater(engine.reconcile(), throwsA(isA<OfflineError>()));
      expect(gateway.calls.where((c) => c.startsWith('events@')), isEmpty);
    });

    test('placeholder runs are not fetched', () async {
      await engine.runs.startTask(
        botId: 'default',
        sessionId: null,
        input: 'x',
      );
      await engine.reconcile();
      expect(gateway.calls.where((c) => c.startsWith('getRun')), isEmpty);
    });
  });

  group('/events', () {
    setUp(() async {
      engine.online = true;
      await engine.reconcile();
      gateway.calls.clear();
    });

    test(
      'a disconnect during the reopen after a reset leaves no socket',
      () async {
        // The reset closes the old connection slowly; disconnect() lands while
        // the reopen waits for that. No socket may open after it (spec §8).
        final hold = Completer<void>();
        await engine.disconnect();
        gateway.holdEventsCancel = hold;
        engine.online = true;
        await engine.reconcile();
        gateway.holdEventsCancel = null;
        gateway.calls.clear();

        gateway.eventsCtl!.add(const CompanionReset());
        await settle();
        final disconnecting = engine.disconnect();
        hold.complete();
        await disconnecting;
        await settle();

        expect(gateway.calls, isNot(contains('events@null')));
        expect(engine.online, isFalse);
      },
    );

    test('stores the seq after each event', () async {
      gateway.eventsCtl!.add(
        const CompanionEventMessage(seq: 5, kind: 'run.started'),
      );
      await settle();
      expect(await engine.settings.lastSeq('s1'), 5);
    });

    test('event: reset clears the seq and redoes the inbox step', () async {
      gateway.eventsCtl!.add(
        const CompanionEventMessage(seq: 9, kind: 'run.started'),
      );
      await settle();
      gateway.inbox = [item('new')];
      gateway.eventsCtl!.add(const CompanionReset());
      await settle();
      expect(await engine.settings.lastSeq('s1'), isNull);
      // The inbox is redone, then /events reopens from the start.
      expect(gateway.calls, ['inbox', 'events@null']);
      expect((await engine.inbox.item('new'))!.status, InboxStatus.pending);

      // The next reconnect starts /events from the beginning.
      await engine.disconnect();
      engine.online = true;
      await engine.reconcile();
      expect(gateway.eventsFrom, isNull);
    });

    test(
      'an approval request refetches the inbox and sets the run waiting',
      () async {
        await addRun('r1', 'running');
        gateway.inbox = [item('i1', runId: 'r1')];
        gateway.eventsCtl!.add(
          const CompanionEventMessage(
            seq: 10,
            kind: 'approval.requested',
            payload: {'runId': 'r1'},
          ),
        );
        await settle();
        expect((await engine.runs.run('r1'))!.status, RunStatus.waiting);
        expect((await engine.inbox.item('i1'))!.status, InboxStatus.pending);
      },
    );

    test('appearance.changed tells the bot list to refresh', () async {
      final changed = <String>[];
      final sub = engine.appearanceChanges.listen(changed.add);
      addTearDown(sub.cancel);
      gateway.eventsCtl!.add(
        const CompanionEventMessage(
          seq: 12,
          kind: 'appearance.changed',
          payload: {'botId': 'scout', 'sessionId': null},
        ),
      );
      await settle();
      expect(changed, ['scout']);
      expect(await engine.settings.lastSeq('s1'), 12);
    });

    test('device.revoked signs out', () async {
      gateway.eventsCtl!.add(
        const CompanionEventMessage(seq: 11, kind: 'device.revoked'),
      );
      await settle();
      expect(authLost, 1);
    });
  });

  group('messages bots sent on their own', () {
    BotMessageDto msg(int id, {String botId = 'default'}) => BotMessageDto(
      id: id,
      botId: botId,
      text: 'brief $id',
      createdAt: DateTime.utc(2026, 12, 15, 8, id),
    );

    Future<List<Message>> thread() =>
        engine.messages.watchSession('main').first;

    Future<void> addMain(String botId, String sessionId) =>
        engine.servers.upsertSession(
          Session(
            id: sessionId,
            botId: botId,
            isMain: true,
            pinned: false,
            archived: false,
          ),
        );

    test(
      'land in the main thread as finished bot messages, page by page, once',
      () async {
        await addMain('default', 'main');
        gateway.botMessages = [msg(1), msg(2), msg(3)];
        gateway.messagesPage = 2;
        await engine.refreshBotMessages();
        expect(gateway.calls, ['messages:0', 'messages:2', 'messages:3']);
        final rows = await thread();
        expect(rows.map((m) => (m.id, m.role, m.status, m.content)), [
          ('bot:1', 'assistant', 'done', 'brief 1'),
          ('bot:2', 'assistant', 'done', 'brief 2'),
          ('bot:3', 'assistant', 'done', 'brief 3'),
        ]);
        expect(await engine.settings.messagesAfter('s1'), 3);

        // Asked again from 0 (a lost cursor): nothing is duplicated.
        await engine.settings.setMessagesAfter('s1', 0);
        await engine.refreshBotMessages();
        expect(await thread(), hasLength(3));
      },
    );

    test(
      'a bot this phone has not opened yet gets its Bot Chat opened',
      () async {
        await addMain('default', 'main');
        gateway.botMessages = [msg(1), msg(2, botId: 'research'), msg(3)];
        await engine.refreshBotMessages();
        expect(gateway.calls, contains('openBotChat:research'));
        expect((await thread()).map((m) => m.id), ['bot:1', 'bot:3']);
        expect(
          (await engine.messages.watchSession('research-chat').first).map(
            (m) => m.id,
          ),
          ['bot:2'],
        );
        expect(
          (await engine.servers.mainSession('research'))?.id,
          'research-chat',
        );
        expect(await engine.settings.messagesAfter('s1'), 3);
      },
    );

    test('a deleted bot\'s message is skipped, not waited on', () async {
      await addMain('default', 'main');
      gateway
        ..botMessages = [msg(1, botId: 'gone'), msg(2)]
        ..failNext('openBotChat', [
          const RejectedError('not_found', status: 404),
        ]);
      await engine.refreshBotMessages();
      expect((await thread()).map((m) => m.id), ['bot:2']);
      expect(await engine.settings.messagesAfter('s1'), 2);
    });

    test('offline while opening a Bot Chat, the cursor waits there', () async {
      await addMain('default', 'main');
      gateway
        ..botMessages = [msg(1), msg(2, botId: 'research'), msg(3)]
        ..failNext('openBotChat', [const OfflineError()]);
      await engine.refreshBotMessages();
      expect((await thread()).map((m) => m.id), ['bot:1']);
      expect(await engine.settings.messagesAfter('s1'), 1);

      await engine.refreshBotMessages();
      expect((await thread()).map((m) => m.id), ['bot:1', 'bot:3']);
      expect(await engine.settings.messagesAfter('s1'), 3);
    });

    test('message.created on /events fetches the new message', () async {
      await addMain('default', 'main');
      engine.online = true;
      await engine.reconcile();
      gateway.calls.clear();
      gateway.botMessages = [msg(1)];
      gateway.eventsCtl!.add(
        const CompanionEventMessage(
          seq: 20,
          kind: 'message.created',
          payload: {'messageId': 1},
        ),
      );
      await settle();
      // The second call finds nothing more.
      expect(gateway.calls, ['messages:0', 'messages:1']);
      expect((await thread()).single.content, 'brief 1');
      expect(await engine.settings.lastSeq('s1'), 20);
    });
  });

  group('run streams and the snapshot merge', () {
    test('events become steps; a replayed seq is not duplicated', () async {
      await addRun('r1', 'running');
      for (final e in [
        const RunEventMessage(1, event: 'tool.started', data: {'tool': 'ls'}),
        const RunEventMessage(2, event: 'message.delta'),
        const RunEventMessage(1, event: 'tool.started', data: {'tool': 'ls'}),
      ]) {
        await engine.runs.applyStreamEvent('r1', e);
      }
      expect((await steps('r1')).map((s) => (s.seq, s.label)), [(1, 'ls')]);
      expect((await engine.runs.run('r1'))!.lastEventId, 2);
    });

    test(
      'a snapshot overwrites the run, keeps steps, and flags the gap',
      () async {
        await addRun('r1', 'running');
        await engine.runs.applyStreamEvent(
          'r1',
          const RunEventMessage(3, event: 'tool.started', data: {'tool': 'ls'}),
        );

        await engine.runs.applyStreamEvent(
          'r1',
          const RunSnapshot(
            57,
            run: RunDto(runId: 'r1', status: 'waiting', title: 'Deploy'),
          ),
        );

        final run = (await engine.runs.run('r1'))!;
        expect(run.status, RunStatus.waiting);
        expect(run.title, 'Deploy');
        expect(run.stepsTruncated, isTrue);
        expect(run.lastEventId, 57);
        expect((await steps('r1')).map((s) => s.seq), [3]);

        // Live steps after the snapshot are added under their seq.
        await engine.runs.applyStreamEvent(
          'r1',
          const RunEventMessage(
            58,
            event: 'tool.completed',
            data: {'tool': 'ls'},
          ),
        );
        expect((await steps('r1')).map((s) => s.seq), [3, 58]);
      },
    );

    test(
      'a reattached stream applies the snapshot and stops when terminal',
      () async {
        await addRun('r1', 'running', lastEventId: 3);
        gateway.runs['r1'] = const RunDto(runId: 'r1', status: 'running');
        engine.online = true;
        await engine.reconcile();

        gateway.runStreams['r1']!
          ..add(
            const RunSnapshot(
              90,
              run: RunDto(runId: 'r1', status: 'running'),
            ),
          )
          ..add(const RunEventMessage(91, event: 'run.completed'));
        await settle();

        final run = (await engine.runs.run('r1'))!;
        expect(run.status, RunStatus.completed);
        expect(run.stepsTruncated, isTrue);
        expect(run.endedAt, isNotNull);
        expect(gateway.runStreams['r1']!.hasListener, isFalse);
      },
    );
  });

  group('inbox merge', () {
    test('items gone from the server are resolved or expired', () async {
      await engine.inbox.mergePending([
        item('answered', expiresAt: clock.now.add(const Duration(minutes: 5))),
        item(
          'timedout',
          expiresAt: clock.now.subtract(const Duration(seconds: 1)),
        ),
        item('stays'),
      ]);
      await engine.inbox.mergePending([item('stays')]);
      expect(
        (await engine.inbox.item('answered'))!.status,
        InboxStatus.resolved,
      );
      expect(
        (await engine.inbox.item('timedout'))!.status,
        InboxStatus.expired,
      );
      expect((await engine.inbox.item('stays'))!.status, InboxStatus.pending);
    });

    test('a queued answer is not undone by a stale fetch', () async {
      await engine.inbox.mergePending([item('i1')]);
      await engine.inbox.resolve('i1', {'choice': 'deny'});
      await engine.inbox.mergePending([item('i1')]);
      expect((await engine.inbox.item('i1'))!.status, InboxStatus.resolved);
    });

    test('notifiedLocally survives a refresh', () async {
      await engine.inbox.mergePending([item('i1')]);
      await engine.inbox.markNotified('i1');
      await engine.inbox.mergePending([item('i1')]);
      expect((await engine.inbox.item('i1'))!.notifiedLocally, isTrue);
    });
  });

  test('connect reconciles, then drains the outbox', () async {
    await engine.messages.send(
      serverId: 's1',
      botId: 'default',
      sessionId: 'main',
      content: 'queued while offline',
    );
    await engine.connect();
    expect(gateway.calls.first, 'capabilities');
    expect(gateway.calls.last, 'message:queued while offline');
  });

  test('disconnect closes every stream', () async {
    await addRun('r1', 'running');
    gateway.runs['r1'] = const RunDto(runId: 'r1', status: 'running');
    await engine.connect();
    await engine.disconnect();
    expect(gateway.eventsCtl!.hasListener, isFalse);
    expect(gateway.runStreams['r1']!.hasListener, isFalse);
  });
}
