// Live check of push, scheduled tasks and rooms against a real Hermes, the
// push relay and ntfy. Not part of `flutter test` (it lives outside test/).
// Run from app/ against a stack like relay/live/run.sh's (Hermes 1.0.3 with
// hermes-mobile-app-connector 2.0.3 on two bots, `default` and `scout`, the
// scripted fake model, the relay in Hermes's network, ntfy with a
// read-only `phone` user):
//
//   HERMES_URL=http://127.0.0.1:47120 HERMES_USER=admin HERMES_PASSWORD=... \
//   RELAY_URL=http://127.0.0.1:47088 NTFY_URL=http://127.0.0.1:47080 \
//   NTFY_AUTH=phone:... \
//     flutter test tool/hermes_live/push_tasks_live_test.dart
//
// The phone is played by this test: its UnifiedPush endpoint is an ntfy
// topic it reads over HTTP. Every step goes through the app's own code: the
// backend adapter and the generated client (push setup, tasks, rooms), the
// push decoder ([HermesPushMessage]), the notification builder and the
// notification's buttons ([PromptAnswerer], on a fresh socket).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:botbotbot/data/background/push_notifications.dart';
import 'package:botbotbot/hermes/auth/hermes_sign_in.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:botbotbot/hermes/push/hermes_push_message.dart';
import 'package:botbotbot/hermes/push/prompt_answer.dart';
import 'package:botbotbot/hermes/push/push_pairing_store.dart';
import 'package:botbotbot/hermes/push/push_relay_settings.dart';
import 'package:botbotbot/core/push/push_api.dart';
import 'package:botbotbot/l10n/gen/app_localizations_en.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

final _env = Platform.environment;
final address = _env['HERMES_URL'] ?? 'http://127.0.0.1:47120';
final user = _env['HERMES_USER'] ?? 'admin';
final password = _env['HERMES_PASSWORD'] ?? '';
final relayUrl = _env['RELAY_URL'] ?? 'http://127.0.0.1:47088';
final ntfyUrl = _env['NTFY_URL'] ?? 'http://127.0.0.1:47080';
final ntfyAuth = _env['NTFY_AUTH'] ?? '';

void log(String step, Object what) => stdout.writeln('[$step] $what');

String short(String? s) =>
    s == null ? 'null' : (s.length > 70 ? '${s.substring(0, 70)}…' : s);

/// The phone's side of ntfy: every message on [topic] so far.
Future<List<List<int>>> readTopic(String topic) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(
      Uri.parse('$ntfyUrl/$topic/json?poll=1&since=all'),
    );
    req.headers.set(
      'authorization',
      'Basic ${base64.encode(utf8.encode(ntfyAuth))}',
    );
    final res = await req.close();
    final text = await res.transform(utf8.decoder).join();
    return [
      for (final line in const LineSplitter().convert(text))
        if (jsonDecode(line) case {
          'event': 'message',
          'message': final String m,
        })
          utf8.encode(m),
    ];
  } finally {
    client.close();
  }
}

/// Waits for a push on [topic] that [match]es, opened with the app's code.
Future<HermesPushMessage> waitPush(
  String topic,
  PushPairingStore store,
  bool Function(HermesPushMessage m) match, {
  Duration timeout = const Duration(seconds: 90),
  Set<String>? seen,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    for (final bytes in await readTopic(topic)) {
      final m = await HermesPushMessage.open(bytes, store);
      if (m == null) continue;
      final key = '${m.kind}:${m.eventId}:${m.requestId}:${m.issuedAt}';
      if (seen != null && !seen.add(key)) continue;
      if (match(m)) {
        log(
          'push',
          '${m.kind.name} bot=${m.bot} opened=${m.opened} '
              '${utf8.encode(utf8.decode(bytes)).length} bytes: '
              '"${m.title}" / "${m.subtitle}" / "${short(m.body)}" '
              'session=${m.sessionId} request=${m.requestId}',
        );
        return m;
      }
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw TimeoutException('no matching push on $topic');
}

void main() {
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});

  test('live: push, tasks and rooms', () async {
    try {
      await _run();
    } on DioException catch (e) {
      log(
        'failed',
        '${e.requestOptions.method} ${e.requestOptions.path}: '
            '${e.response?.statusCode} ${e.response?.data}',
      );
      rethrow;
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}

Future<void> _run() async {
  {
    final signIn = HermesSignIn(address);
    final c = await signIn.withPassword(username: user, password: password);
    final machine = HermesMachine(address: address);
    await machine.credentials.write(c);
    await PushRelaySettingsStore().write(
      address,
      PushRelaySettings(
        phoneRelay: relayUrl,
        hermesRelay: PushRelaySettings.bundledHermesRelay,
        ntfy: ntfyUrl,
      ),
    );
    final client = api.CompanionApi(
      Dio(BaseOptions(baseUrl: address))..httpClientAdapter = machine.adapter,
    ).api;
    final store = PushPairingStore();
    final topic = 'upAppLive${Random().nextInt(1 << 30)}';
    final seen = <String>{};

    // --- push: pair every bot, register the endpoint ---------------------
    final caps = await client.getCapabilities();
    log(
      'GET /capabilities',
      'push=${caps.features.push} ntfy=${caps.features.ntfyUrl}',
    );
    expect(caps.features.push, isNotEmpty);
    await client.putPushRegistration(
      body: api.PushRegistrationRequest(
        provider: api.PushRegistrationRequestProvider.unifiedpush,
        endpoint: '$ntfyUrl/$topic?up=1',
      ),
    );
    final pairings = await store.of(address);
    log('PUT /push/registration', [
      for (final p in pairings) '${p.bot}: ${p.installId.substring(0, 12)}…',
    ]);
    expect(pairings.map((p) => p.bot), containsAll(['default', 'scout']));
    // A second registration (another phone, or this one again) keeps the
    // bots' install keys.
    await client.putPushRegistration(
      body: api.PushRegistrationRequest(
        provider: api.PushRegistrationRequestProvider.unifiedpush,
        endpoint: '$ntfyUrl/$topic?up=1',
      ),
    );
    final again = await store.of(address);
    expect(
      {for (final p in again) p.bot: p.installKey},
      {for (final p in pairings) p.bot: p.installKey},
    );
    log('re-register', 'install keys kept');

    final test = await client.sendTestPush();
    final testPush = await waitPush(
      topic,
      store,
      (m) => m.kind == HermesPushKind.test,
      seen: seen,
    );
    expect(testPush.requestId, test.msgId);

    // --- an approval, pushed, answered from a fresh socket ---------------
    final created = await machine.socket.callMap('session.create', {});
    final sid = created['session_id']! as String;
    final approvalSeen = Completer<void>();
    final sub = machine.socket.events.listen((e) {
      if (e.type.contains('approval') && !approvalSeen.isCompleted) {
        approvalSeen.complete();
      }
    });
    await machine.socket.callMap('prompt.submit', {
      'session_id': sid,
      'text': 'clean up #scenario:approval-terminal',
      'submission_id': 'live-${Random().nextInt(1 << 30)}',
    });
    await approvalSeen.future.timeout(const Duration(seconds: 30));
    await sub.cancel();
    // The answer below goes over a socket of its own, as a notification's
    // button does when the app is not running.
    final approval = await waitPush(
      topic,
      store,
      (m) => m.kind == HermesPushKind.approval && m.sessionId == sid,
      seen: seen,
    );
    expect(approval.opened, isTrue);
    expect(approval.requestId, isNotNull);
    final strings = PushNotificationStrings.fromL10n(AppLocalizationsEn());
    final n = describeHermesNotification(strings, approval);
    log(
      'notification',
      '"${n.title}" "${n.body.split('\n').first}" '
          'group=${n.android.groupKey} buttons=${[for (final a in n.android.actions ?? const []) a.title]}',
    );
    expect(n.android.actions, hasLength(2));
    final result = await PromptAnswerer().approve(
      address: address,
      sessionId: sid,
      requestId: approval.requestId!,
      choice: 'once',
    );
    log('Allow once (fresh socket)', result.name);
    expect(result, ActionResult.applied);
    final reply = await waitPush(
      topic,
      store,
      (m) => m.kind == HermesPushKind.reply && m.sessionId == sid,
      seen: seen,
    );
    expect(reply.body, contains('approval scenario finished'));
    final twice = await PromptAnswerer().approve(
      address: address,
      sessionId: sid,
      requestId: approval.requestId!,
      choice: 'once',
    );
    log('Allow once again', twice.name);
    expect(twice, ActionResult.alreadyResolved);

    // --- a task that delivers to push ------------------------------------
    final task = await client.createTask(
      id: 'scout',
      body: const api.TaskCreate(
        name: 'live push task',
        prompt: 'Say something short.',
        schedule: 'every 1d',
        notify: api.TaskCreateNotify.always,
        runNow: true,
      ),
    );
    log(
      'POST /bots/scout/tasks',
      '${task.id} notify=${task.notify.value} '
          'next=${task.nextRunAt} running=${task.runningSince}',
    );
    final delivery = await waitPush(
      topic,
      store,
      (m) => m.kind == HermesPushKind.delivery && m.bot == 'scout',
      seen: seen,
    );
    expect(delivery.subtitle, 'live push task');
    var runs = <api.TaskRun>[];
    for (
      var i = 0;
      i < 30 && runs.every((r) => r.status == api.TaskRunStatus.running);
      i++
    ) {
      runs = await client.listTaskRuns(id: 'scout', jid: task.id);
      if (runs.isEmpty || runs.first.status == api.TaskRunStatus.running) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    log('GET …/runs', [
      for (final r in runs) '${r.status.value} "${short(r.summary)}"',
    ]);
    expect(runs, isNotEmpty);
    final got = await client.getTask(id: 'scout', jid: task.id);
    log(
      'GET …/tasks/{jid}',
      'lastStatus=${got.lastStatus} runs=${got.runCount}',
    );
    final paused = await client.updateTask(
      id: 'scout',
      jid: task.id,
      body: const api.TaskUpdate(
        enabled: false,
        notify: api.TaskUpdateNotify.changes,
        reportTo: api.TaskUpdateReportTo.chat,
        chatSessionId: 'live-follow-up',
      ),
    );
    log(
      'PATCH',
      'enabled=${paused.enabled} notify=${paused.notify.value} '
          'reportTo=${paused.reportTo.value} chat=${paused.chatSessionId}',
    );
    expect(paused.enabled, isFalse);
    expect(paused.notify, api.TaskNotify.changes);
    expect(paused.reportTo, api.TaskReportTo.chat);
    expect(paused.chatSessionId, 'live-follow-up');
    final all = await client.listTasks();
    log('GET /tasks', [for (final t in all) '${t.botId}/${t.name}']);
    final activity = await client.getActivity();
    log(
      'GET /activity',
      'running=${activity.running.length} '
          'upNext=${activity.upNext.length} recent=${[for (final r in activity.recent) '${r.name}:${r.status.value}']} '
          'webhooks=${activity.webhookRuns.length}',
    );
    expect(activity.recent.any((r) => r.taskId == task.id), isTrue);
    await client.deleteTask(id: 'scout', jid: task.id);
    expect((await client.listTasks()).any((t) => t.id == task.id), isFalse);
    log('DELETE', 'gone');

    // --- a room with two bots --------------------------------------------
    final changed = <Object?>[];
    final watch = machine.socket.events
        .where((e) => e.type == 'groups.changed')
        .listen((e) => changed.add(e.payload));
    final room = await client.createRoom(
      body: const api.RoomCreate(name: 'Live room', bots: ['default', 'scout']),
    );
    log('POST /rooms', '${room.id} bots=${room.bots}');
    final said = await client.sendRoomMessage(
      rid: room.id,
      body: const api.RoomSend(text: 'Hello both, one short line each.'),
    );
    log('POST …/messages', 'seq=${said.seq}');
    final pushesBefore = (await readTopic(topic)).length;
    var page = await client.listRoomMessages(rid: room.id);
    Set<String?> authors() =>
        {for (final m in page.messages) m.author}..remove(null);
    for (var i = 0; i < 40 && authors().length < 2; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      page = await client.listRoomMessages(rid: room.id);
    }
    log('GET …/messages', [
      for (final m in page.messages)
        '${m.seq} ${m.author ?? 'you'}: ${short(m.text)}',
    ]);
    // Both bots answered. A failed turn (the room log's turn.failed) is a
    // line with no text, which the room shows as "<bot> couldn't answer":
    // it does not count. (A home others may write to made the second bot's
    // turns fail with `runtime_draining`; deploy/hermes/seed.sh keeps it
    // go-w.)
    final answered = {
      for (final m in page.messages)
        if (m.author != null && m.text.trim().isNotEmpty) m.author,
    };
    log('room authors', authors());
    expect(answered, containsAll(['default', 'scout']));
    log(
      'groups.changed',
      '${changed.length} events, first: ${changed.firstOrNull}',
    );
    // Whether the connector pushes room messages: count what reached the
    // phone's topic while both bots answered in the room.
    await Future<void>.delayed(const Duration(seconds: 3));
    final roomPushes = [
      for (final bytes in (await readTopic(topic)).skip(pushesBefore))
        await HermesPushMessage.open(bytes, store),
    ];
    log('room pushes', [
      for (final m in roomPushes)
        '${m?.kind.name} bot=${m?.bot} session=${m?.sessionId} '
            'platform=${m?.platform} source=${m?.source} thread=${m?.threadId} '
            '"${short(m?.title)}" / "${short(m?.body)}"',
    ]);
    final later = await client.listRoomMessages(
      rid: room.id,
      since: page.latestSeq,
    );
    log('since=${page.latestSeq}', '${later.messages.length} new');
    final rooms = await client.listRooms();
    log('GET /rooms', [
      for (final r in rooms)
        '${r.name}: ${r.lastAuthor} "${short(r.lastText)}"',
    ]);
    expect(rooms.any((r) => r.id == room.id), isTrue);
    await client.deleteRoom(rid: room.id);
    expect((await client.listRooms()).any((r) => r.id == room.id), isFalse);
    await watch.cancel();
    log('DELETE /rooms', 'disbanded');

    // --- unregister: the endpoint leaves the relay ------------------------
    await client.putPushRegistration(
      body: const api.PushRegistrationRequest(
        provider: api.PushRegistrationRequestProvider.none,
      ),
    );
    expect(await store.of(address), isEmpty);
    log('unregister', 'pairings forgotten here; bots stay paired on Hermes');
    await machine.close();
    signIn.close();
  }
}
