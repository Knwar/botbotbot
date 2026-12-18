import 'dart:async';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Stop, redirect and queue while a bot replies, and side chats kept here.
void main() {
  late AppDatabase db;
  late FakeGateway gateway;
  late FakeClock clock;
  late SyncEngine engine;

  setUp(() async {
    db = memoryDatabase();
    gateway = FakeGateway();
    clock = FakeClock();
    engine = SyncEngine(
      db: db,
      gateway: gateway,
      serverId: 's1',
      clock: clock.call,
    );
    await engine.servers.addServer('s1', 'https://c.example.ts.net');
  });

  tearDown(() async {
    await engine.disconnect();
    await settle();
    await db.close();
  });

  Future<List<Message>> thread([String sid = 'chat']) async =>
      (await engine.messages.session(sid))
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  List<String> sent() => [
    for (final c in gateway.calls)
      if (c.startsWith('message:')) c.substring(8),
  ];

  /// Sends [text] with a reply that streams until the test closes it.
  Future<StreamController<ChatStreamEvent>> sendHeld(String text) async {
    final reply = StreamController<ChatStreamEvent>();
    gateway
      ..chatRunKey = 'run_1'
      ..chatReplyCtl = reply;
    await engine.send(
      serverId: 's1',
      botId: 'scout',
      sessionId: 'chat',
      content: text,
    );
    await settle();
    return reply;
  }

  Future<void> queue(String text) => engine.enqueue(
    serverId: 's1',
    botId: 'scout',
    sessionId: 'chat',
    content: text,
  );

  group('stop', () {
    test('a stopped reply keeps its text and is marked stopped', () async {
      await engine.connect();
      final reply = await sendHeld('write a long story');
      reply.add(const ChatTextDelta('Once upon'));
      await settle();
      expect(await engine.messages.busy('chat'), isTrue);

      await engine.stopTurn(botId: 'scout', sessionId: 'chat', runId: 'run_1');
      expect(gateway.calls, contains('stop:run_1'));
      reply.add(const ChatDone(stopped: true));
      await reply.close();
      await settle();

      final answer = (await thread()).last;
      expect(answer.content, 'Once upon');
      expect(answer.status, MessageStatus.stopped);
      final run = await engine.runs.run('run_1');
      expect(run?.status, RunStatus.stopped);
      expect(await engine.messages.busy('chat'), isFalse);
    });

    test('a reply no stream is reading ends as stopped at once', () async {
      await engine.chat.begin(
        runId: 'run_9',
        botId: 'scout',
        sessionId: 'chat',
        viaStream: true,
      );
      await engine.stopTurn(botId: 'scout', sessionId: 'chat', runId: 'run_9');

      final answer = await (db.select(
        db.messages,
      )..where((m) => m.id.equals(ChatRepository.assistantId('run_9')))).get();
      expect(answer.single.status, MessageStatus.stopped);
    });

    test('a refused stop leaves the queue flowing and says why', () async {
      await engine.queue.add(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'later',
      );
      gateway.failNext('stop', [
        const RejectedError('run_not_started', status: 409),
      ]);
      await expectLater(
        engine.stopTurn(botId: 'scout', sessionId: 'chat', runId: 'chat:x'),
        throwsA(
          isA<RejectedError>().having((e) => e.code, 'code', 'run_not_started'),
        ),
      );
      expect(await engine.queue.paused('chat'), isFalse);
    });
  });

  group('queue', () {
    test('a queued message goes when the reply ends, in order', () async {
      await engine.connect();
      final reply = await sendHeld('first');
      await queue('second');
      await queue('third');
      await settle();
      expect(sent(), ['first']);
      expect((await engine.queue.watch('chat').first).map((q) => q.content), [
        'second',
        'third',
      ]);

      gateway.chatReplyCtl = StreamController<ChatStreamEvent>();
      final next = gateway.chatReplyCtl!;
      reply.add(const ChatDone());
      await reply.close();
      await settle();
      await settle();
      expect(sent(), ['first', 'second']);

      next.add(const ChatDone());
      await next.close();
      await settle();
      await settle();
      expect(sent(), ['first', 'second', 'third']);
      expect(await engine.queue.next('chat'), isNull);
    });

    test('queued in a quiet session, it goes at once', () async {
      await engine.connect();
      gateway.chatReply = const [ChatDone()];
      await queue('hello');
      await settle();
      expect(sent(), ['hello']);
    });

    test('after a Stop the queue waits until resumed', () async {
      await engine.connect();
      final reply = await sendHeld('first');
      await queue('second');
      await engine.stopTurn(botId: 'scout', sessionId: 'chat', runId: 'run_1');
      expect(await engine.queue.paused('chat'), isTrue);
      reply.add(const ChatDone(stopped: true));
      await reply.close();
      await settle();
      await settle();
      expect(sent(), ['first']);

      gateway.chatReply = const [ChatDone()];
      await engine.resumeQueue('chat');
      await settle();
      expect(sent(), ['first', 'second']);
      expect(await engine.queue.paused('chat'), isFalse);
    });

    test('sending anew un-pauses a stopped queue', () async {
      await engine.queue.setPaused('chat', true);
      await engine.send(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'go on',
      );
      expect(await engine.queue.paused('chat'), isFalse);
    });

    test('what was queued before the app closed goes on reconnect', () async {
      // Left in the database by the last run of the app.
      await engine.queue.add(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'from before',
      );
      gateway.chatReply = const [ChatDone()];
      await engine.connect();
      await settle();
      expect(sent(), ['from before']);
    });

    test('edit and remove', () async {
      final a = await engine.queue.add(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'teh typo',
      );
      await engine.queue.edit(a, 'the typo');
      expect((await engine.queue.byId(a))?.content, 'the typo');
      expect(await engine.queue.remove(a), isTrue);
      expect(await engine.queue.remove(a), isFalse);
    });
  });

  group('redirect', () {
    test('steers the running reply and shows the text as sent', () async {
      await engine.steer(
        botId: 'scout',
        sessionId: 'chat',
        runId: 'run_1',
        text: 'shorter please',
      );
      expect(gateway.calls, contains('steer:run_1:shorter please'));
      final m = (await thread()).single;
      expect(m.role, 'user');
      expect(m.content, 'shorter please');
      expect(m.status, MessageStatus.sent);
    });

    test('a refused redirect adds nothing', () async {
      gateway.failNext('steer', [
        const RejectedError('steer_not_accepted', status: 409),
      ]);
      await expectLater(
        engine.steer(
          botId: 'scout',
          sessionId: 'chat',
          runId: 'run_1',
          text: 'x',
        ),
        throwsA(isA<RejectedError>()),
      );
      expect(await thread(), isEmpty);
    });

    test('a queued message leaves the queue only once steered', () async {
      final id = await engine.queue.add(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'chat',
        content: 'also check prices',
      );
      gateway.failNext('steer', [const OfflineError()]);
      await expectLater(
        engine.steerQueued(id: id, runId: 'run_1'),
        throwsA(isA<OfflineError>()),
      );
      expect(await engine.queue.byId(id), isNotNull);

      await engine.steerQueued(id: id, runId: 'run_1');
      expect(await engine.queue.byId(id), isNull);
      expect((await thread()).single.content, 'also check prices');
    });
  });

  group('side chats', () {
    Future<Session?> row(String id) => (db.select(
      db.sessions,
    )..where((s) => s.id.equals(id))).getSingleOrNull();

    test('a listed chat is stored; a change keeps the other fields', () async {
      final at = DateTime.utc(2026, 12, 10);
      await engine.sideChats.applyList('scout', [
        SessionDto(id: 'ideas', title: 'Ideas', pinned: true, lastActive: at),
      ]);
      await engine.updateSideChat('scout', 'ideas', title: 'Launch ideas');
      expect(gateway.calls, contains('updateSession:ideas,title=Launch ideas'));

      final s = (await row('ideas'))!;
      expect(s.title, 'Launch ideas');
      expect(s.pinned, isTrue);
      expect(s.archived, isFalse);
      expect(s.lastActive?.toUtc(), at);
    });

    test('archived here, it is in the local Archived list', () async {
      await engine.sideChats.applyList('scout', const [
        SessionDto(id: 'a', title: 'A'),
        SessionDto(id: 'b', title: 'B'),
      ]);
      await engine.updateSideChat('scout', 'a', archived: true);
      expect((await engine.sideChats.archived('scout')).map((s) => s.id), [
        'a',
      ]);
    });

    test('a refused change is not stored', () async {
      await engine.sideChats.applyList('scout', const [
        SessionDto(id: 'a', title: 'A'),
      ]);
      gateway.failNext('updateSession', [const OfflineError()]);
      await expectLater(
        engine.updateSideChat('scout', 'a', pinned: true),
        throwsA(isA<OfflineError>()),
      );
      expect((await row('a'))!.pinned, isFalse);
    });

    test('deleting forgets the chat, its messages and its queue', () async {
      await engine.sideChats.applyList('scout', const [
        SessionDto(id: 'a', title: 'A'),
      ]);
      await engine.messages.addSteer('a', 'hi');
      await engine.queue.add(
        serverId: 's1',
        botId: 'scout',
        sessionId: 'a',
        content: 'later',
      );

      await engine.deleteSideChat('scout', 'a');
      expect(gateway.calls, contains('deleteSession:a'));
      expect(await row('a'), isNull);
      expect(await thread('a'), isEmpty);
      expect(await engine.queue.next('a'), isNull);
    });

    test('a chat Hermes is replying in is not deleted (409)', () async {
      await engine.sideChats.applyList('scout', const [
        SessionDto(id: 'a', title: 'A'),
      ]);
      await engine.messages.addSteer('a', 'hi');
      gateway.failNext('deleteSession', [
        const RejectedError('session_active_turn', status: 409),
      ]);
      await expectLater(
        engine.deleteSideChat('scout', 'a'),
        throwsA(isA<RejectedError>().having((e) => e.status, 'status', 409)),
      );
      expect(await row('a'), isNotNull);
      expect(await thread('a'), hasLength(1));
    });
  });

  group('search', () {
    Future<void> message(String sid, String id, String text, {int min = 0}) =>
        db
            .into(db.messages)
            .insert(
              MessagesCompanion.insert(
                id: id,
                sessionId: sid,
                role: 'assistant',
                content: text,
                status: MessageStatus.done,
                createdAt: clock.now.add(Duration(minutes: min)),
              ),
            );

    setUp(() async {
      await engine.sideChats.applyList('scout', const [
        SessionDto(id: 'pricing', title: 'Pricing ideas'),
        SessionDto(id: 'trip', title: 'Trip'),
        SessionDto(id: 'task', title: 'Weekly brief'),
      ]);
      await engine.sideChats.applyList('other', const [
        SessionDto(id: 'elsewhere', title: 'Pricing elsewhere'),
      ]);
      await message('trip', 'm1', 'Flights are cheaper in May');
      await message('trip', 'm2', 'Pricing for hotels: 100% booked', min: 1);
      await message('task', 'm3', 'pricing report');
      await message('pricing', 'm4', 'a_b test');
    });

    test('titles first, then the newest matching messages', () async {
      final hits = await engine.sideChats.search(
        'scout',
        'PRICING',
        exclude: {'task'},
      );
      expect(
        [for (final h in hits) '${h.sessionId}:${h.messageId}'],
        ['pricing:null', 'trip:m2'],
      );
      expect(hits.last.text, 'Pricing for hotels: 100% booked');
    });

    test('% and _ are matched as typed', () async {
      expect(
        (await engine.sideChats.search(
          'scout',
          '100%',
        )).map((h) => h.messageId),
        ['m2'],
      );
      expect(
        (await engine.sideChats.search('scout', 'a_b')).map((h) => h.messageId),
        ['m4'],
      );
      expect(await engine.sideChats.search('scout', '0_%'), isEmpty);
    });

    test('an archived chat is found and marked', () async {
      await engine.sideChats.change('scout', 'trip', archived: true);
      final hit = (await engine.sideChats.search('scout', 'flights')).single;
      expect(hit.archived, isTrue);
      expect(hit.messageId, 'm1');
    });

    test('a Bot Chat is not a side chat', () async {
      await (db.update(db.sessions)..where((s) => s.id.equals('trip'))).write(
        const SessionsCompanion(isMain: Value(true)),
      );
      expect(await engine.sideChats.search('scout', 'flights'), isEmpty);
      expect(await engine.sideChats.search('scout', '  '), isEmpty);
    });
  });
}
