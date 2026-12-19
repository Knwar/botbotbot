import 'dart:convert';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/hermes/chat/hermes_chat.dart';
import 'package:botbotbot/hermes/chat/hermes_chat_gateway.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../data/support/fakes.dart' show memoryDatabase;
import 'support/fake_hermes.dart';
import 'support/fake_hermes_chat.dart';

// No testWidgets here: the chat uses a real socket.
void main() {
  late FakeHermesServer server;
  late FakeHermesChat fake;
  late HermesMachine machine;
  late Dio dio;
  late HermesChatGateway gateway;
  late ApiClient api;

  setUp(() async {
    server = await FakeHermesServer.start();
    fake = FakeHermesChat(server.hermes);
    server.hermes.addProfile('scout', displayName: 'Scout');
    server.hermes.profiles.first
      ..['model'] = 'fake-model'
      ..['provider'] = 'custom';
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({
      ServerStore.urlKey: server.address,
    });
    machine = HermesMachine(address: server.address);
    await machine.credentials.write(
      await machine.signIn.withPassword(
        username: 'admin',
        password: 'secret-pw',
      ),
    );
    dio = Dio(BaseOptions(baseUrl: server.address))
      ..httpClientAdapter = machine.adapter;
    gateway = HermesChatGateway(machine.context, DioCompanionGateway(dio));
    api = CompanionApi(dio).api;
  });

  tearDown(() async {
    await machine.close();
    await server.close();
  });

  Future<void> tick([int ms = 60]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  Future<String> newChat([String bot = 'default']) async =>
      (await gateway.createSession(bot)).id;

  group('chat over the socket', () {
    test('a message streams its reply: text, thinking, tools, done', () async {
      final sid = await newChat();
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'check the disk',
        idempotencyKey: 'k1',
      );
      final s = fake.sessions[sid]!;
      expect(s.pending.single['input_id'], 'k1');
      expect(turn.runKey, 'chat:$sid:${s.pending.single['admission_id']}');
      final events = <ChatStreamEvent>[];
      final done = turn.events.forEach(events.add);
      await tick();
      fake
        ..thinking(sid, 'Look at df first.')
        ..tool(
          sid,
          'terminal',
          context: 'df -h',
          args: {'command': 'df -h'},
          result: '/dev/sda1 40%',
        )
        ..say(sid, 'The disk ')
        ..say(sid, 'is 40% full.')
        ..finish(sid);
      await done;
      expect(
        events.whereType<ChatTextDelta>().map((e) => e.text).join(),
        'The disk is 40% full.',
      );
      expect(events.whereType<ChatThinking>().single.text, 'Look at df first.');
      final tools = events.whereType<ChatToolEvent>().toList();
      expect(tools.first.started, isTrue);
      expect(tools.first.label, 'terminal');
      expect(tools.first.preview, 'df -h');
      expect(tools.first.args, '{"command":"df -h"}');
      expect(tools.last.started, isFalse);
      expect(tools.last.preview, '/dev/sda1 40%');
      final end = events.last as ChatDone;
      expect(end.failed, isFalse);
      expect(end.stopped, isFalse);
      expect(end.reasoning, ['Look at df first.']);
      expect(end.tools.single.output, '/dev/sda1 40%');
    });

    test('a resent message Hermes already took follows that one', () async {
      final sid = await newChat();
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'hi',
        idempotencyKey: 'k1',
      );
      final again = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'hi',
        idempotencyKey: 'k1',
      );
      final s = fake.sessions[sid]!;
      expect(s.pending, hasLength(1));
      expect(again.runKey, 'chat:$sid:${s.pending.single['admission_id']}');
      final text = again.events
          .where((e) => e is ChatTextDelta)
          .map((e) => (e as ChatTextDelta).text)
          .join();
      await tick();
      fake
        ..say(sid, 'hello')
        ..finish(sid);
      expect(await text, 'hello');
    });

    test('a photo goes first, then is named in the message', () async {
      final sid = await newChat();
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'what is this?',
        idempotencyKey: 'k1',
        images: ['data:image/png;base64,${base64.encode(tinyPng)}'],
      );
      expect(server.hermes.socketCalls, contains('runtime.describe'));
      expect(server.hermes.socketCalls, contains('image.attach_bytes'));
      final att = fake.sessions[sid]!.attachments.single! as List;
      expect((att.single as Map)['mime'], 'image/png');
      expect(
        (att.single as Map)['path'],
        startsWith('/opt/data/cache/images/'),
      );
    });

    test('a Hermes command runs on Hermes; its output is the reply', () async {
      final sid = await newChat();
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: '/usage',
        idempotencyKey: 'k1',
      );
      final events = await turn.events.toList();
      expect((events.first as ChatTextDelta).text, 'Output of /usage');
      expect(events.last, isA<ChatDone>());
      expect(fake.slashCommands, ['/usage']);
      expect(fake.sessions[sid]!.pending, isEmpty);
    });

    test('a skill command sends the message it makes', () async {
      final sid = await newChat();
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: '/plan my week',
        idempotencyKey: 'k1',
      );
      expect(turn.runKey, startsWith('chat:$sid:'));
      expect(
        fake.sessions[sid]!.messages.last['content'],
        'Use the plan skill: make a plan',
      );
    });

    test('an unknown slash word goes as text', () async {
      final sid = await newChat();
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: '/etc/hosts is broken',
        idempotencyKey: 'k1',
      );
      expect(fake.slashCommands, isEmpty);
      expect(
        fake.sessions[sid]!.messages.last['content'],
        '/etc/hosts is broken',
      );
    });

    test('stop ends the turn as stopped; steer joins it', () async {
      final sid = await newChat();
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'long job',
        idempotencyKey: 'k1',
      );
      final events = turn.events.toList();
      await tick();
      await gateway.steerRun('default', turn.runKey!, 'also say hi');
      expect(fake.steers, ['also say hi']);
      await gateway.stopRun('default', turn.runKey!);
      final end = (await events).last as ChatDone;
      expect(end.stopped, isTrue);
      await expectLater(
        gateway.steerRun('default', turn.runKey!, 'too late'),
        throwsA(isA<RejectedError>().having((e) => e.status, 'status', 409)),
      );
      // Stopping again is fine.
      await gateway.stopRun('default', turn.runKey!);
    });

    test('a dropped socket: the reply catches up and goes on', () async {
      final sid = await newChat();
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'hi',
        idempotencyKey: 'k1',
      );
      final text = turn.events
          .where((e) => e is ChatTextDelta)
          .map((e) => (e as ChatTextDelta).text)
          .join();
      await tick();
      fake.say(sid, 'one ');
      await tick();
      await server.hermes.dropSockets();
      // Said while the phone was away: only the replay brings it.
      fake.say(sid, 'two ');
      await tick(1500);
      expect(server.hermes.socketCalls, contains('session.events.since'));
      fake
        ..say(sid, 'three')
        ..finish(sid);
      expect(await text, 'one two three');
    });

    test('Hermes restarted: the reply ends with an error (recovered from '
        'the transcript)', () async {
      final sid = await newChat();
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'hi',
        idempotencyKey: 'k1',
      );
      final done = turn.events.toList();
      await tick();
      fake.restart();
      await server.hermes.dropSockets();
      await expectLater(done, throwsA(isA<RemoteError>()));
    });

    test('events() says when the inbox changed', () async {
      final sid = await newChat();
      final seen = <CompanionEventMessage>[];
      final sub = gateway
          .events(lastSeq: 7)
          .listen((e) => seen.add(e as CompanionEventMessage));
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'clean up',
        idempotencyKey: 'k1',
      );
      await tick();
      fake.ask(sid, 'rm -rf /tmp/x');
      await tick();
      expect(seen.first.kind, 'inbox.changed');
      expect(seen.first.seq, 8);
      await sub.cancel();
    });

    test('Run as task: a message followed under the run names', () async {
      final sid = await newChat();
      final run = await gateway.createRun(
        botId: 'default',
        sessionId: sid,
        input: 'summarise the logs',
        idempotencyKey: 'k1',
      );
      expect(run.runId, startsWith('chat:$sid:'));
      expect((await gateway.getRun('default', run.runId)).status, 'running');
      final events = gateway.runEvents('default', run.runId).toList();
      await tick();
      fake
        ..tool(sid, 'terminal', context: 'tail log')
        ..say(sid, 'All quiet.')
        ..finish(sid);
      final names = [
        for (final e in await events) (e as RunEventMessage).event,
      ];
      expect(names, [
        'tool.started',
        'tool.completed',
        'message.delta',
        'run.completed',
      ]);
      expect((await gateway.getRun('default', run.runId)).status, 'completed');
    });

    test('a second bot: calls carry its profile', () async {
      final sid = await newChat('scout');
      expect(fake.sessions[sid]!.profile, 'scout');
      final turn = await gateway.sendChatMessage(
        botId: 'scout',
        sessionId: sid,
        content: 'hi',
        idempotencyKey: 'k1',
      );
      expect(turn.runKey, startsWith('chat:$sid:'));
    });
  });

  group('handlers', () {
    test('sessions: list, create, rename, pin, archive, delete', () async {
      final sid = await newChat();
      fake.sessions[sid]!.title = 'Plans';
      fake.add('default', source: 'telegram');
      final list = await gateway.listSessions('default');
      expect(list.single.id, sid);
      expect(list.single.title, 'Plans');

      final renamed = await gateway.updateSession(
        'default',
        sid,
        title: 'Trip',
        pinned: true,
      );
      expect(renamed.title, 'Trip');
      expect(renamed.pinned, isTrue);
      expect(fake.sessions[sid]!.title, 'Trip');

      await gateway.updateSession('default', sid, archived: true);
      expect(await gateway.listSessions('default'), isEmpty);
      final archived = await gateway.listArchivedSessions('default');
      expect(archived.single.id, sid);

      await gateway.deleteSession('default', sid);
      expect(fake.sessions.containsKey(sid), isFalse);
    });

    test('transcript and the conversations from elsewhere', () async {
      final sid = await newChat();
      fake.autoReply = 'pong';
      final turn = await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'ping',
        idempotencyKey: 'k1',
      );
      await turn.events.drain<void>();
      final rows = await gateway.listSessionTranscript('default', sid);
      expect([for (final r in rows) r.role], ['user', 'assistant']);
      expect(rows.last.content, 'pong');

      fake.add('default', source: 'telegram', title: 'From Telegram');
      final other = await api.listOtherSessions(id: 'default');
      expect(other.sessions.single.source, 'telegram');
      expect(other.sessions.single.title, 'From Telegram');
    });

    test('Bot Chat: one session per bot', () async {
      final a = await gateway.openBotChat('scout');
      final b = await gateway.openBotChat('scout');
      expect(a, b);
      expect(fake.sessions[a]!.title, botChatTitle);
      expect(fake.sessions[a]!.profile, 'scout');
      await expectLater(
        gateway.openBotChat('nobody'),
        throwsA(isA<RejectedError>().having((e) => e.status, 'status', 404)),
      );
    });

    test('inbox: a waiting approval is listed, answered once', () async {
      // Started from another device: found through session.active_list.
      final s = fake.add('scout');
      s.subscribers.clear();
      s.pending.add({
        'admission_id': 'adm-x',
        'input_id': 'other',
        'status': 'started',
      });
      final promptId = fake.ask(s.id, 'sudo rm -rf /var/cache');
      final items = await gateway.getPendingInbox();
      final item = items.single;
      expect(item.botId, 'scout');
      expect(item.kind, 'approval');
      expect(item.summary, 'sudo rm -rf /var/cache');
      expect(item.risk, 'high');
      expect(item.promptId, promptId);
      expect(item.runId, 'chat:${s.id}:adm-x');
      expect(item.payload['choices'], ['once', 'deny', 'session', 'always']);
      // Found on an attach, not seen asked: when it ends is not known.
      expect(item.expiresAt, isNull);

      final done = await gateway.resolve(item.id, {'choice': 'once'});
      expect(done.status, 'resolved');
      expect(fake.answers.single['choice'], 'once');
      expect(fake.answers.single['execution_generation'], s.generation);
      await expectLater(
        gateway.resolve(item.id, {'choice': 'once'}),
        throwsA(
          isA<RejectedError>()
              .having((e) => e.status, 'status', 409)
              .having((e) => e.code, 'code', 'already_resolved'),
        ),
      );
      expect(await gateway.getPendingInbox(), isEmpty);
    });

    test('inbox: a question takes an answer; a bad body is refused', () async {
      final sid = await newChat();
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'plan',
        idempotencyKey: 'k1',
      );
      await tick();
      fake.ask(sid, 'Which day?', kind: 'clarify');
      await tick();
      final item = (await gateway.getPendingInbox()).single;
      expect(item.kind, 'clarify');
      expect(item.summary, 'Which day?');
      expect(item.expiresAt, isNotNull);
      await expectLater(
        gateway.resolve(item.id, {'choice': 'once'}),
        throwsA(isA<RejectedError>().having((e) => e.status, 'status', 400)),
      );
      final done = await gateway.resolve(item.id, {'choiceId': 'yes'});
      expect(done.resolution, {'choiceId': 'yes'});
      expect(fake.answers.single['answer'], 'yes');
    });

    test('inbox: an answer after the socket dropped still lands', () async {
      final sid = await newChat();
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'clean',
        idempotencyKey: 'k1',
      );
      await tick();
      fake.ask(sid, 'rm -rf build');
      await tick();
      final item = (await gateway.getPendingInbox()).single;
      await server.hermes.dropSockets();
      await tick(1500);
      final done = await gateway.resolve(item.id, {'choice': 'deny'});
      expect(done.status, 'resolved');
      expect(fake.answers.single['choice'], 'deny');
    });

    test('retry: asks the bot again in the same chat', () async {
      final sid = await newChat();
      await gateway.sendChatMessage(
        botId: 'default',
        sessionId: sid,
        content: 'clean',
        idempotencyKey: 'k1',
      );
      await tick();
      fake.ask(sid, 'rm -rf build');
      await tick();
      final item = (await gateway.getPendingInbox()).single;
      fake.finish(sid, status: 'error');
      await tick();
      expect(await gateway.retryInboxItem(item.id), isNull);
      expect(
        fake.sessions[sid]!.messages.last['content'],
        "The approval for 'rm -rf build' expired before I answered. "
        'Please ask me again.',
      );
      await expectLater(
        gateway.retryInboxItem('hx-unknown'),
        throwsA(isA<RejectedError>().having((e) => e.status, 'status', 404)),
      );
    });

    test(
      'messages: results filed in the bots\' inboxes, oldest first',
      () async {
        final run = fake.add('scout', source: 'cron');
        run.messages.add({
          'role': 'assistant',
          'content': 'Daily summary: all good.',
          'timestamp': 1797650001.0,
        });
        fake.inboxItems['scout'] = [
          {
            'session_id': run.id,
            'job_id': 'j1',
            'job_name': 'Daily',
            'delivered_at': 1797650002.5,
            'preview': 'Daily summary',
            'unread': true,
            'running': false,
          },
        ];
        fake.inboxItems['default'] = [
          {
            'session_id': 'gone',
            'job_id': 'j2',
            'job_name': 'Ping',
            'delivered_at': 1797650001.0,
            'preview': 'pong',
            'unread': true,
            'running': false,
          },
        ];
        final raw = await dio.get<Object?>(
          '/messages',
          options: Options(validateStatus: (_) => true),
        );
        expect(raw.statusCode, 200, reason: '${raw.data}');
        final list = await gateway.listMessages();
        expect(
          [for (final m in list) m.text],
          ['pong', 'Daily summary: all good.'],
        );
        expect(list.last.botId, 'scout');
        expect(list.last.id, 1797650002500);
        expect(await gateway.listMessages(after: list.last.id), isEmpty);
      },
    );

    test('chat settings: the session\'s own model and effort', () async {
      final sid = await newChat();
      var s = await api.getChatSettings(id: 'default', sid: sid);
      expect(s.model, isNull);
      expect(s.bot.model, 'fake-model');
      expect(s.efforts, ['none', 'low', 'high']);

      s = await api.putChatSettings(
        id: 'default',
        sid: sid,
        body: const ChatSettingsUpdate(
          model: 'plain-model',
          provider: 'custom',
          reasoningEffort: ChatSettingsUpdateReasoningEffort.high,
        ),
      );
      expect(s.model, 'plain-model');
      expect(s.reasoningEffort, 'high');
      expect(s.reasoning, isFalse);
      expect(fake.sessions[sid]!.model, 'plain-model');

      s = await api.putChatSettings(
        id: 'default',
        sid: sid,
        body: const ChatSettingsUpdate(model: ''),
      );
      expect(s.model, isNull);
    });

    test('files, media and voice', () async {
      expect(
        await gateway.uploadFile('default', name: 'a/b.txt', bytes: [104, 105]),
        startsWith('/opt/data/uploads/'),
      );
      expect(fake.uploads.single, contains('filename="a_b.txt"'));

      server.hermes.statusOf.remove('/api/files/download');
      fake.files['/opt/data/out/report.txt'] = utf8.encode('report');
      final media = await dio.get<List<int>>(
        '/bots/default/media',
        queryParameters: {'path': '/opt/data/out/report.txt'},
        options: Options(responseType: ResponseType.bytes),
      );
      expect(utf8.decode(media.data!), 'report');
      expect(media.headers.value('content-type'), startsWith('text/plain'));
      final secret = await dio.get<Object?>(
        '/bots/default/media',
        queryParameters: {'path': '/opt/data/.env'},
        options: Options(validateStatus: (_) => true),
      );
      expect(secret.statusCode, 404);

      final voice = await api.getBotVoice(id: 'default');
      expect(voice.speechToText.available, isTrue);
      expect(voice.readAloud.available, isFalse);
      expect(voice.readAloud.reason, 'not_set_up');
      final heard = await api.transcribeBotVoice(
        id: 'default',
        body: const VoiceClip(audio: 'AAAA', mimeType: 'audio/mp4'),
      );
      expect(heard.text, 'hello there');
      final spoken = await api.speakBotVoice(
        id: 'default',
        body: const SpeakRequest(text: 'hi'),
      );
      expect(spoken.mimeType, 'audio/mpeg');
    });
  });

  group('sync engine', () {
    late AppDatabase db;
    late SyncEngine engine;

    setUp(() async {
      db = memoryDatabase();
      engine = SyncEngine(db: db, gateway: gateway, serverId: 's1');
      await engine.servers.addServer('s1', server.address);
    });

    tearDown(() async {
      await engine.disconnect();
      await tick();
      await db.close();
    });

    Future<List<Message>> thread(String sid) async =>
        (await engine.messages.session(sid))
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    test('two bots chat at once; replies land in their threads', () async {
      fake.autoReply = null;
      final a = await newChat('default');
      final b = await newChat('scout');
      await engine.connect();
      await engine.send(
        serverId: 's1',
        botId: 'default',
        sessionId: a,
        content: 'hello A',
      );
      await engine.send(
        serverId: 's1',
        botId: 'scout',
        sessionId: b,
        content: 'hello B',
      );
      await tick(200);
      fake
        ..say(b, 'from scout')
        ..say(a, 'from hermes')
        ..finish(a)
        ..finish(b);
      await tick(300);
      expect((await thread(a)).last.content, 'from hermes');
      expect((await thread(b)).last.content, 'from scout');
      expect((await thread(a)).last.status, MessageStatus.done);
    });

    test('the app closed mid-reply: reopened, the reply is finished from '
        'the transcript', () async {
      final sid = await newChat();
      await engine.connect();
      await engine.send(
        serverId: 's1',
        botId: 'default',
        sessionId: sid,
        content: 'write a poem',
      );
      await tick(200);
      fake.say(sid, 'Roses ');
      await tick();
      // Closed: the stream goes with it.
      await engine.disconnect();
      await machine.socket.close();
      fake
        ..say(sid, 'are red.')
        ..finish(sid);

      final machine2 = HermesMachine(address: server.address);
      addTearDown(machine2.close);
      final dio2 = Dio(BaseOptions(baseUrl: server.address))
        ..httpClientAdapter = machine2.adapter;
      final engine2 = SyncEngine(
        db: db,
        gateway: HermesChatGateway(machine2.context, DioCompanionGateway(dio2)),
        serverId: 's1',
      );
      addTearDown(engine2.disconnect);
      await engine2.connect();
      await engine2.openSession('default', sid);
      await tick(1200);
      final answer = (await thread(sid)).last;
      expect(answer.content, 'Roses are red.');
    });
  });
}
