import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/hermes/backend/tasks/tasks_handlers.dart'
    show silentSuffix;
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:botbotbot/hermes/push/prompt_answer.dart';
import 'package:botbotbot/hermes/push/push_pairing_store.dart';
import 'package:botbotbot/hermes/push/push_registrar.dart';
import 'package:botbotbot/hermes/push/push_relay_settings.dart';
import 'package:botbotbot/hermes/push/sealed_preview.dart';
import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hermes.dart';
import 'support/fake_hermes_extras.dart';

const _endpoint = 'https://ntfy.example.ts.net:8443/upabc?up=1';

Matcher _problem(int status, String code) => isA<DioException>()
    .having((e) => e.response?.statusCode, 'status', status)
    .having((e) => (e.response?.data as Map?)?['code'], 'code', code);

// No testWidgets here: the handlers use a real socket.
void main() {
  late FakeHermesServer server;
  late HermesMachine machine;
  late ApiClient api;
  late FakeConnector connector;
  late FakeRelay relay;
  late FakeCron cron;
  late FakeGroups groups;

  setUp(() async {
    server = await FakeHermesServer.start();
    server.hermes.addProfile('scout', displayName: 'Scout');
    connector = FakeConnector(server.hermes)..bots = ['default', 'scout'];
    cron = FakeCron(server.hermes);
    groups = FakeGroups(server.hermes);
    relay = FakeRelay();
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
    machine.context.cache.put(relayAdapterKey, relay);
    api = CompanionApi(
      Dio(BaseOptions(baseUrl: server.address))
        ..httpClientAdapter = machine.adapter,
    ).api;
  });
  tearDown(() async {
    await machine.close();
    await server.close();
  });

  Future<void> register([String endpoint = _endpoint]) =>
      api.putPushRegistration(
        body: PushRegistrationRequest(
          provider: PushRegistrationRequestProvider.unifiedpush,
          endpoint: endpoint,
        ),
      );

  group('push', () {
    test(
      'capabilities offer UnifiedPush when the connector is ready',
      () async {
        final c = await api.getCapabilities();
        expect(c.features.push, [CapabilitiesFeaturesPushItem.unifiedpush]);
        expect(c.features.ntfyUrl, startsWith('http://127.0.0.1:8443'));
      },
    );

    test(
      'no connector: no push in the capabilities, 409 on register',
      () async {
        connector.installed = false;
        final c = await api.getCapabilities();
        expect(c.features.push, isEmpty);
        await expectLater(
          register(),
          throwsA(_problem(409, 'push_unavailable')),
        );
      },
    );

    test(
      'pairs every bot with the bundled relay and registers the endpoint',
      () async {
        await register();
        expect(connector.calls, [
          'GET default',
          'POST default',
          'GET scout',
          'POST scout',
        ]);
        expect(
          connector.pairings['scout']!['relay_url'],
          PushRelaySettings.bundledHermesRelay,
        );
        final stored = await PushPairingStore().of(server.address);
        expect(stored.map((p) => p.bot), ['default', 'scout']);
        for (final p in stored) {
          expect(p.installKey, connector.pairings[p.bot]!['install_key']);
          expect(p.previewKey, connector.pairings[p.bot]!['preview_key']);
          expect(p.installId, SealedPreview.installIdOf(p.installKey));
          expect(p.endpoint, _endpoint);
          expect(relay.endpoints[p.installKey], {_endpoint});
        }
      },
    );

    test(
      'registering again keeps the keys; a new endpoint replaces the old',
      () async {
        await register();
        final keys = {
          for (final p in await PushPairingStore().of(server.address))
            p.bot: p.installKey,
        };
        await register('https://ntfy.example.ts.net:8443/upnew?up=1');
        final again = await PushPairingStore().of(server.address);
        expect({for (final p in again) p.bot: p.installKey}, keys);
        for (final key in keys.values) {
          expect(relay.endpoints[key], {
            'https://ntfy.example.ts.net:8443/upnew?up=1',
          });
        }
        expect(connector.calls, isNot(contains(startsWith('DELETE'))));
      },
    );

    test('a bot that pushes to another relay is left alone', () async {
      connector.pairElsewhere('scout', 'https://push.example.com');
      await register();
      expect(connector.calls, ['GET default', 'POST default', 'GET scout']);
      expect(
        connector.pairings['scout']!['relay_url'],
        'https://push.example.com',
      );
      expect((await PushPairingStore().of(server.address)).map((p) => p.bot), [
        'default',
      ]);
    });

    test('a bad endpoint is 400', () async {
      await expectLater(
        register('not a url'),
        throwsA(_problem(400, 'invalid_endpoint')),
      );
    });

    test(
      'turning push off unregisters the endpoint and never unpairs',
      () async {
        await register();
        await api.putPushRegistration(
          body: const PushRegistrationRequest(
            provider: PushRegistrationRequestProvider.none,
          ),
        );
        expect(relay.calls.where((c) => c.path == '/unregister'), hasLength(2));
        expect(relay.endpoints.values, everyElement(isEmpty));
        expect(await PushPairingStore().of(server.address), isEmpty);
        expect(connector.pairings.keys, ['default', 'scout']);
        expect(connector.calls, isNot(contains(startsWith('DELETE'))));
      },
    );

    test(
      'the test push is sealed with the bot\'s keys and opens here',
      () async {
        await expectLater(
          api.sendTestPush(),
          throwsA(_problem(409, 'push_not_registered')),
        );
        await register();
        final sent = await api.sendTestPush();
        final notify = relay.calls.last;
        expect(notify.path, '/notify');
        final p = (await PushPairingStore().of(server.address)).first;
        expect(p.bot, 'default');
        expect(notify.auth, 'Bearer ${p.installKey}');
        expect(notify.body['body'], 'New activity. Open Hermes Agent to view.');
        final m = HermesPushMessage.fromJson({
          ...notify.body,
          'relay': {'v': 1, 'install_id': p.installId},
        }, p);
        expect(m.kind, HermesPushKind.test);
        expect(m.opened, isTrue);
        expect(m.requestId, sent.msgId);
      },
    );

    test('acks are accepted and do nothing', () async {
      await api.ackPush(body: const AckPushRequest(msgId: 'm1'));
    });
  });

  group('a machine link', () {
    test('gives the relay, ntfy and token it carries', () {
      final s = PushRelaySettings.fromLink(
        'botbotbot://hermes?u=https%3A%2F%2Fbox.tail1.ts.net'
        '&relay=https%3A%2F%2Fbox.tail1.ts.net%3A8444%2F'
        '&ntfy=https%3A%2F%2Fbox.tail1.ts.net%3A8443'
        '&hermes_relay=http%3A%2F%2F127.0.0.1%3A8089&relay_token=t1',
      )!;
      expect(s.phoneRelay, 'https://box.tail1.ts.net:8444');
      expect(s.ntfy, 'https://box.tail1.ts.net:8443');
      expect(s.hermesRelay, 'http://127.0.0.1:8089');
      expect(s.registerToken, 't1');
    });

    test('a missing or bad field takes the bundled value', () {
      final s = PushRelaySettings.fromLink(
        'botbotbot://hermes?u=https%3A%2F%2Fbox.example.com'
        '&ntfy=https%3A%2F%2Fntfy.example.com&relay=ftp%3A%2F%2Fx',
      )!;
      expect(s.ntfy, 'https://ntfy.example.com');
      expect(s.phoneRelay, 'https://box.example.com:8444');
      expect(s.hermesRelay, PushRelaySettings.bundledHermesRelay);
      expect(s.registerToken, isNull);
    });

    test('no fields, no address, or not a machine link: null', () {
      expect(
        PushRelaySettings.fromLink(
          'botbotbot://hermes?u=https%3A%2F%2Fbox.example.com',
        ),
        isNull,
      );
      expect(
        PushRelaySettings.fromLink('botbotbot://hermes?ntfy=https%3A%2F%2Fn'),
        isNull,
      );
      expect(PushRelaySettings.fromLink('https://box.example.com'), isNull);
      expect(
        PushRelaySettings.fromLink(
          'botbotbot://pair?u=https%3A%2F%2Fb&ntfy=https%3A%2F%2Fn',
        ),
        isNull,
      );
    });
  });

  group('answering from the notification', () {
    late List<Map<String, Object?>> responded;
    setUp(() {
      responded = [];
      server.hermes.methods['session.resume'] = (p) => {
        'session_id': p['session_id'],
        'execution_generation': 2,
        'prompts': [
          {'prompt_id': 'p1', 'execution_generation': 3, 'kind': 'approval'},
        ],
      };
      server.hermes.methods['approval.respond'] = (p) {
        responded.add(p);
        return {'status': 'resolved'};
      };
      server.hermes.methods['clarify.respond'] = (p) {
        responded.add(p);
        return {'status': 'resolved'};
      };
    });

    test('an approval is answered on a socket of its own', () async {
      final r = await PromptAnswerer().approve(
        address: server.address,
        sessionId: 's1',
        requestId: 'p1',
        choice: 'deny',
      );
      expect(r, ActionResult.applied);
      expect(responded.single, {
        'session_id': 's1',
        'execution_generation': 3,
        'prompt_id': 'p1',
        'choice': 'deny',
      });
    });

    test('a typed answer goes to clarify.respond', () async {
      final r = await PromptAnswerer().answer(
        address: server.address,
        sessionId: 's1',
        requestId: 'p1',
        text: 'main',
      );
      expect(r, ActionResult.applied);
      expect(responded.single['answer'], 'main');
    });

    test('a prompt that is gone was answered elsewhere', () async {
      final r = await PromptAnswerer().approve(
        address: server.address,
        sessionId: 's1',
        requestId: 'p9',
        choice: 'once',
      );
      expect(r, ActionResult.alreadyResolved);
      expect(responded, isEmpty);
    });

    test('a signed-out phone reads as expired', () async {
      server.hermes.revokeAll();
      final r = await PromptAnswerer().approve(
        address: server.address,
        sessionId: 's1',
        requestId: 'p1',
        choice: 'once',
      );
      expect(r, ActionResult.expired);
    });
  });

  group('tasks', () {
    test('a new task that notifies delivers to push', () async {
      final t = await api.createTask(
        id: 'scout',
        body: const TaskCreate(
          name: 'Digest',
          prompt: 'Read my feeds.',
          schedule: 'every 1d',
          notify: TaskCreateNotify.always,
        ),
      );
      final job = cron.jobs[t.id]!;
      expect(job['deliver'], 'push');
      expect(job['prompt'], 'Read my feeds.');
      expect(job['profile'], 'scout');
      expect(t.botId, 'scout');
      expect(t.notify, TaskNotify.always);
      expect(t.reportTo, TaskReportTo.thread);
      expect(t.prompt, 'Read my feeds.');
    });

    test(
      'only on changes asks for [SILENT]; never is local; chat adds Bot Chat',
      () async {
        final changes = await api.createTask(
          id: 'default',
          body: const TaskCreate(
            name: 'A',
            prompt: 'Check.',
            schedule: 'every 1h',
            notify: TaskCreateNotify.changes,
            reportTo: TaskCreateReportTo.chat,
          ),
        );
        expect(cron.jobs[changes.id]!['prompt'], 'Check.$silentSuffix');
        expect(cron.jobs[changes.id]!['deliver'], 'bot-chat,push');
        expect(changes.prompt, 'Check.');
        expect(changes.notify, TaskNotify.changes);
        expect(changes.reportTo, TaskReportTo.chat);
        final never = await api.createTask(
          id: 'default',
          body: const TaskCreate(
            name: 'B',
            prompt: 'Quietly.',
            schedule: 'every 1h',
            notify: TaskCreateNotify.never,
          ),
        );
        expect(cron.jobs[never.id]!['deliver'], 'local');
        expect(never.notify, TaskNotify.never);
      },
    );

    test('an unknown bot is 404; a bad body is 400', () async {
      await expectLater(
        api.createTask(
          id: 'nobody',
          body: const TaskCreate(name: 'A', prompt: 'B', schedule: 'every 1h'),
        ),
        throwsA(_problem(404, 'bot_not_found')),
      );
      await expectLater(
        api.createTask(
          id: 'scout',
          body: const TaskCreate(name: ' ', prompt: 'B', schedule: 'every 1h'),
        ),
        throwsA(_problem(400, 'validation_failed')),
      );
      await expectLater(
        api.getTask(id: 'scout', jid: 'abcdefabcdef'),
        throwsA(_problem(404, 'task_not_found')),
      );
    });

    test(
      'list across bots; one bot\'s; a task of another bot is not found',
      () async {
        final a = cron.addJob('default', name: 'Main');
        cron.addJob('scout', name: 'Scout job');
        cron.addJob('gone', name: 'Of a deleted bot');
        expect((await api.listTasks()).map((t) => t.name), [
          'Main',
          'Scout job',
        ]);
        expect((await api.listTasks(bot: 'scout')).map((t) => t.name), [
          'Scout job',
        ]);
        await expectLater(
          api.getTask(id: 'scout', jid: a['id']! as String),
          throwsA(_problem(404, 'task_not_found')),
        );
      },
    );

    test('get counts the finished runs', () async {
      final j = cron.addJob('scout', deliver: 'push');
      final jid = j['id']! as String;
      cron
        ..addRun(jid, text: 'one')
        ..addRun(jid, text: 'two')
        ..addRun(jid, text: '', ended: false);
      final t = await api.getTask(id: 'scout', jid: jid);
      expect(t.runCount, 2);
      expect(t.lastStatus, 'ok');
    });

    test(
      'edit: pause, notify, report to chat and the follow-up chat',
      () async {
        final j = cron.addJob('scout', deliver: 'telegram:123,push');
        final jid = j['id']! as String;
        final t = await api.updateTask(
          id: 'scout',
          jid: jid,
          body: const TaskUpdate(
            enabled: false,
            notify: TaskUpdateNotify.changes,
            reportTo: TaskUpdateReportTo.chat,
            chatSessionId: 's42',
          ),
        );
        expect(cron.changes, contains('pause $jid'));
        expect(cron.jobs[jid]!['deliver'], 'bot-chat,telegram:123,push');
        expect(cron.jobs[jid]!['prompt'], 'Read my feeds.$silentSuffix');
        expect(t.enabled, isFalse);
        expect(t.notify, TaskNotify.changes);
        expect(t.reportTo, TaskReportTo.chat);
        expect(t.chatSessionId, 's42');
        final scout = server.hermes.profiles.firstWhere(
          (p) => p['name'] == 'scout',
        );
        expect(((scout['ui_meta']! as Map)['botbotbot'] as Map)['taskChats'], {
          jid: 's42',
        });
        final off = await api.updateTask(
          id: 'scout',
          jid: jid,
          body: const TaskUpdate(enabled: true, notify: TaskUpdateNotify.never),
        );
        expect(cron.changes, contains('resume $jid'));
        expect(cron.jobs[jid]!['deliver'], 'bot-chat,telegram:123');
        expect(off.notify, TaskNotify.never);
        expect(off.chatSessionId, 's42');
      },
    );

    test('run now, its runs with the answer, and a silent run', () async {
      final j = cron.addJob('scout', deliver: 'push');
      final jid = j['id']! as String;
      final t = await api.runTask(id: 'scout', jid: jid);
      expect(t.id, jid);
      expect(cron.changes, ['trigger $jid']);
      cron.addRun(
        jid,
        text: '[SILENT]',
        at: DateTime.now().add(const Duration(minutes: 1)),
      );
      final runs = await api.listTaskRuns(id: 'scout', jid: jid);
      expect(runs.map((r) => r.status), [
        TaskRunStatus.silent,
        TaskRunStatus.done,
      ]);
      expect(runs.last.summary, 'All quiet on the feeds.');
      expect(runs.last.durationSec, 42);
      expect(runs.first.summary, isNull);
    });

    test(
      'stop says whether something ran; delete removes the job and its chat',
      () async {
        final j = cron.addJob(
          'scout',
          live: {'started_at': DateTime.now().toIso8601String()},
        );
        final jid = j['id']! as String;
        expect((await api.stopTask(id: 'scout', jid: jid)).stopped, isTrue);
        expect((await api.stopTask(id: 'scout', jid: jid)).stopped, isFalse);
        await api.updateTask(
          id: 'scout',
          jid: jid,
          body: const TaskUpdate(chatSessionId: 's1'),
        );
        await api.deleteTask(id: 'scout', jid: jid);
        expect(cron.jobs, isEmpty);
        final scout = server.hermes.profiles.firstWhere(
          (p) => p['name'] == 'scout',
        );
        expect(
          ((scout['ui_meta']! as Map)['botbotbot'] as Map)['taskChats'],
          isEmpty,
        );
      },
    );

    test('activity: running, up next, recent runs and webhook runs', () async {
      final now = DateTime.now();
      cron.addJob(
        'scout',
        name: 'Busy',
        live: {'started_at': now.toIso8601String()},
      );
      final done = cron.addJob(
        'default',
        name: 'Done',
        nextRunAt: now.add(const Duration(hours: 1)),
      );
      cron.addRun(
        done['id']! as String,
        text: 'Finished.',
        at: now.subtract(const Duration(hours: 1)),
      );
      cron.addJob(
        'scout',
        name: 'Later',
        nextRunAt: now.add(const Duration(hours: 5)),
      );
      cron.addJob('scout', name: 'Paused', enabled: false);
      cron.webhookSessions['scout'] = [
        {
          'id': 'w1',
          'user_id': 'webhook:github',
          'title': 'Push to main',
          'started_at': now
              .subtract(const Duration(minutes: 3))
              .toIso8601String(),
          'preview': 'Reviewed the push.',
        },
      ];
      final a = await api.getActivity();
      expect(a.running.single.name, 'Busy');
      expect(a.upNext.map((u) => u.name), ['Done', 'Busy', 'Later']);
      expect(a.recent.single.name, 'Done');
      expect(a.recent.single.summary, 'Finished.');
      expect(a.webhookRuns.single.route, 'github');
      expect(a.webhookRuns.single.botId, 'scout');
    });
  });

  group('rooms', () {
    test('a room with two bots: create, talk, read, list, delete', () async {
      final events = <String>[];
      final sub = machine.socket.events.listen((e) => events.add(e.type));
      groups.reply = (bot, text) =>
          bot == 'scout' ? '(pass)' : 'Hi from Hermes.';
      final room = await api.createRoom(
        body: const RoomCreate(name: 'Plans', bots: ['default', 'scout']),
      );
      expect(room.bots, ['default', 'scout']);
      expect(room.name, 'Plans');
      expect(groups.created.single['members'], [
        {
          'member_id': 'hermes',
          'profile': 'default',
          'handle': 'hermes',
          'display_name': 'default',
        },
        {
          'member_id': 'scout',
          'profile': 'scout',
          'handle': 'scout',
          'display_name': 'Scout',
        },
      ]);
      final said = await api.sendRoomMessage(
        rid: room.id,
        body: const RoomSend(text: 'What next?'),
      );
      expect(said.seq, 1);
      expect(said.author, isNull);
      final page = await api.listRoomMessages(rid: room.id);
      expect(page.messages.map((m) => (m.author, m.text)), [
        (null, 'What next?'),
        ('default', 'Hi from Hermes.'),
      ]);
      expect(page.thinking, isEmpty);
      final later = await api.listRoomMessages(
        rid: room.id,
        since: page.latestSeq,
      );
      expect(later.messages, isEmpty);
      final rooms = await api.listRooms();
      expect(rooms.single.lastText, 'Hi from Hermes.');
      expect(rooms.single.lastAuthor, 'default');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(events, contains('groups.changed'));
      await api.deleteRoom(rid: room.id);
      expect(await api.listRooms(), isEmpty);
      await sub.cancel();
    });

    test('a bot still answering is thinking', () async {
      final room = await api.createRoom(
        body: const RoomCreate(name: 'Plans', bots: ['default', 'scout']),
      );
      await api.sendRoomMessage(
        rid: room.id,
        body: const RoomSend(text: 'Hi'),
      );
      groups.logs[room.id]!.add({
        'seq': groups.logs[room.id]!.length + 1,
        'kind': 'turn.started',
        'actor': {'kind': 'gateway'},
        'payload': {'member_id': 'scout', 'profile': 'scout'},
      });
      final page = await api.listRoomMessages(rid: room.id);
      expect(page.thinking, ['scout']);
    });

    test(
      'a bot whose turn failed could not answer: an empty message',
      () async {
        final room = await api.createRoom(
          body: const RoomCreate(name: 'Plans', bots: ['default', 'scout']),
        );
        await api.sendRoomMessage(
          rid: room.id,
          body: const RoomSend(text: 'Hi'),
        );
        final log = groups.logs[room.id]!;
        void add(
          String kind,
          Map<String, Object?> payload, {
          Map<String, Object?>? actor,
        }) => log.add({
          'seq': log.length + 1,
          'kind': kind,
          'actor': actor ?? {'kind': 'gateway'},
          'payload': payload,
        });
        // Hermes names the bot by its member id in turn events.
        add('turn.started', {'member_id': 'scout'});
        add('turn.failed', {'member_id': 'scout', 'error': 'runtime_draining'});
        // A member message with no text is not a message.
        add(
          'message.member',
          {'member_id': 'scout', 'text': '  '},
          actor: {'kind': 'member', 'profile': 'scout'},
        );
        final page = await api.listRoomMessages(rid: room.id);
        expect(page.thinking, isEmpty);
        // The fake answered first; then the failed turn, the room's last line.
        expect(
          (page.messages.last.author, page.messages.last.text),
          ('scout', ''),
        );
        expect(page.messages.where((m) => m.text.trim().isEmpty), hasLength(1));
        final rooms = await api.listRooms();
        expect(rooms.single.lastAuthor, 'scout');
        expect(rooms.single.lastText, '');
      },
    );

    test('one bot, an unknown bot, an unknown room', () async {
      await expectLater(
        api.createRoom(
          body: const RoomCreate(name: 'Solo', bots: ['scout']),
        ),
        throwsA(_problem(400, 'validation_failed')),
      );
      await expectLater(
        api.createRoom(
          body: const RoomCreate(name: 'X', bots: ['scout', 'nobody']),
        ),
        throwsA(_problem(404, 'bot_not_found')),
      );
      await expectLater(
        api.listRoomMessages(rid: 'room-nope'),
        throwsA(_problem(404, 'room_not_found')),
      );
      await expectLater(
        api.deleteRoom(rid: 'room-nope'),
        throwsA(_problem(404, 'room_not_found')),
      );
    });
  });
}
