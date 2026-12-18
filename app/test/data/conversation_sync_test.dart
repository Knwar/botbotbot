import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// An open conversation is kept in step with Hermes's transcript: what was
/// said elsewhere, or while the phone was away, shows up once, and nothing
/// the phone is still sending is lost.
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

  TranscriptRow user(String text, DateTime at) =>
      TranscriptRow(role: 'user', at: at, content: text);
  TranscriptRow bot(String text, DateTime at) => TranscriptRow(
    role: 'assistant',
    at: at,
    content: text,
    finishReason: 'stop',
  );

  Future<List<Message>> thread() async =>
      (await engine.messages.session('main'))
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  test('a Bot Chat never opened here loads for its Chats preview', () async {
    final t = clock.now.subtract(const Duration(hours: 1));
    gateway.transcripts['scout-chat'] = [bot('Found 3 new releases', t)];

    await engine.previewBotChat('scout');
    expect(
      gateway.calls,
      containsAll(['openBotChat:scout', 'transcript:scout-chat']),
    );
    expect((await engine.servers.mainSession('scout'))?.id, 'scout-chat');
    expect(
      (await engine.messages.session('scout-chat')).map((m) => m.content),
      ['Found 3 new releases'],
    );

    // Once per bot.
    gateway.calls.clear();
    await engine.previewBotChat('scout');
    expect(gateway.calls, isEmpty);
  });

  test('opening a chat brings in what the server has', () async {
    final t = clock.now.subtract(const Duration(hours: 2));
    gateway.transcripts['main'] = [
      user('from the laptop', t),
      bot('answered there', t.add(const Duration(seconds: 5))),
    ];

    expect(await engine.openSession('default', 'main'), 2);
    expect((await thread()).map((m) => m.content), [
      'from the laptop',
      'answered there',
    ]);
    // Again: nothing new, nothing twice.
    expect(await engine.backfillSession('default', 'main'), 0);
    expect(await thread(), hasLength(2));
  });

  test('messages missed while offline appear after reconnect', () async {
    await engine.openSession('default', 'main');
    expect(await thread(), isEmpty);

    // Said while the connection was down.
    gateway.transcripts['main'] = [
      user('sent from the web', clock.now),
      bot('a reply you missed', clock.now.add(const Duration(seconds: 3))),
    ];
    await engine.connect();
    await settle();

    expect((await thread()).map((m) => m.content), [
      'sent from the web',
      'a reply you missed',
    ]);
  });

  test('a closed chat is not read on reconnect', () async {
    await engine.openSession('default', 'main');
    engine.closeSession('main');
    gateway.calls.clear();

    await engine.connect();
    await settle();

    expect(gateway.calls, isNot(contains('transcript:main')));
  });

  test(
    'offline, opening a chat throws and the next reconnect catches up',
    () async {
      gateway.failNext('transcript', [const OfflineError()]);
      await expectLater(
        engine.openSession('default', 'main'),
        throwsA(isA<OfflineError>()),
      );

      gateway.transcripts['main'] = [user('later', clock.now)];
      await engine.connect();
      await settle();
      expect((await thread()).single.content, 'later');
    },
  );

  test(
    'a streamed reply that also lands in the transcript shows once',
    () async {
      await engine.openSession('default', 'main');
      gateway.chatRunKey = 'r1';
      gateway.chatReply = const [ChatTextDelta('Hi there'), ChatDone()];
      // Hermes's transcript has the turn by the time the stream ends.
      gateway.transcripts['main'] = [
        user('hello', clock.now),
        bot('Hi there', clock.now.add(const Duration(seconds: 2))),
      ];

      await engine.messages.send(
        serverId: 's1',
        botId: 'default',
        sessionId: 'main',
        content: 'hello',
      );
      engine.online = true;
      await engine.drain();
      await settle();
      await engine.backfillSession('default', 'main');

      final msgs = await thread();
      expect(msgs.where((m) => m.role == 'user').map((m) => m.content), [
        'hello',
      ]);
      expect(msgs.where((m) => m.role == 'assistant').map((m) => m.content), [
        'Hi there',
      ]);
    },
  );

  test(
    'pending sends stay, and the hidden intro prompt is not shown',
    () async {
      await engine.messages.hidePrompt('main', 'Please introduce yourself.');
      final before = clock.now.subtract(const Duration(minutes: 5));
      gateway.transcripts['main'] = [
        user('Please introduce yourself.', before),
        bot("I'm Hermes.", before.add(const Duration(seconds: 4))),
        // Hermes already has the pending message (the send went through, its
        // answer did not arrive yet): the local one stands for it.
        user('still sending', clock.now.add(const Duration(seconds: 1))),
      ];
      await engine.messages.send(
        serverId: 's1',
        botId: 'default',
        sessionId: 'main',
        content: 'still sending',
      );

      await engine.backfillSession('default', 'main');

      final msgs = await thread();
      expect(msgs.map((m) => m.content), ["I'm Hermes.", 'still sending']);
      expect(msgs.last.status, MessageStatus.sending);
    },
  );
}
