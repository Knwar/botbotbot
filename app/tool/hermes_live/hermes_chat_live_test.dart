// Live chat smoke test against a real Hermes (Web Access with sign-in on)
// whose model is the contract fake model (`companion/test/contract/
// fake-model`: `#scenario:<name>` picks a script). Not part of
// `flutter test`. Run from app/:
//
//   HERMES_URL=http://127.0.0.1:44120 HERMES_USER=admin HERMES_PASSWORD=... \
//   HERMES_BOT2=<a second profile, optional> \
//     flutter test tool/hermes_live/hermes_chat_live_test.dart
//
// It chats the way the app does (`HermesChatGateway` over the socket, the
// rest through the backend adapter): a message and its streamed reply, Stop,
// an approval answered after the socket dropped, catch-up of a reply that
// went on while the socket was away, a photo, a Hermes slash command, the
// chat's sessions and settings, and a second bot.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:botbotbot/hermes/chat/hermes_chat_gateway.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

final _env = Platform.environment;
final address = _env['HERMES_URL'] ?? 'http://127.0.0.1:44120';
final user = _env['HERMES_USER'] ?? 'admin';
final password = _env['HERMES_PASSWORD'] ?? '';
final bot2 = _env['HERMES_BOT2'];

void log(String step, Object what) => stdout.writeln('[$step] $what');

/// A 1x1 PNG.
final tinyPng = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// The reply's text and how it ended.
Future<({String text, ChatDone? done, List<ChatStreamEvent> all})> reply(
  ChatTurn turn, {
  Duration timeout = const Duration(seconds: 90),
}) async {
  final all = <ChatStreamEvent>[];
  await turn.events.forEach(all.add).timeout(timeout);
  return (
    text: [
      for (final e in all)
        if (e is ChatTextDelta) e.text,
    ].join(),
    done: all.whereType<ChatDone>().lastOrNull,
    all: all,
  );
}

/// Runs [call], logging a refusal's code before it fails the test.
Future<T> step<T>(String name, Future<T> Function() call) async {
  try {
    return await call();
  } on RejectedError catch (e) {
    log(name, 'refused ${e.status} ${e.code} ${e.detail ?? ''}');
    rethrow;
  }
}

Future<T> eventually<T>(
  Future<T?> Function() probe, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final end = DateTime.now().add(timeout);
  while (true) {
    final v = await probe();
    if (v != null) return v;
    if (DateTime.now().isAfter(end)) throw TimeoutException('eventually');
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}

void main() {
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});

  late HermesMachine machine;
  late HermesChatGateway gw;
  late api.ApiClient client;
  var n = 0;
  String key() => 'live-${DateTime.now().microsecondsSinceEpoch}-${n++}';

  setUpAll(() async {
    machine = HermesMachine(address: address);
    await machine.credentials.write(
      await machine.signIn.withPassword(username: user, password: password),
    );
    final dio = Dio(BaseOptions(baseUrl: address))
      ..httpClientAdapter = machine.adapter;
    gw = HermesChatGateway(machine.context, DioCompanionGateway(dio));
    client = api.CompanionApi(dio).api;
  });

  tearDownAll(() => machine.close());

  test('live: a message and its streamed reply', () async {
    final s = await gw.createSession('default');
    log('createSession', s.id);
    final turn = await gw.sendChatMessage(
      botId: 'default',
      sessionId: s.id,
      content: 'hello from the app',
      idempotencyKey: key(),
    );
    log('runKey', turn.runKey!);
    final r = await reply(turn);
    log('reply', '${r.text} (${r.all.length} events)');
    expect(r.text, contains('hello from the app'));
    expect(r.done?.failed, isFalse);
    final rows = await gw.listSessionTranscript('default', s.id);
    log('transcript', [for (final row in rows) row.role]);
    expect(rows.map((row) => row.role), containsAll(['user', 'assistant']));
  });

  test('live: Stop', () async {
    final s = await gw.createSession('default');
    final turn = await gw.sendChatMessage(
      botId: 'default',
      sessionId: s.id,
      content: 'wait #scenario:slow',
      idempotencyKey: key(),
    );
    final r = reply(turn);
    await Future<void>.delayed(const Duration(seconds: 2));
    await gw.stopRun('default', turn.runKey!);
    final got = await r;
    log('stopped', 'stopped=${got.done?.stopped} text=${got.text}');
    expect(got.done?.stopped, isTrue);
  });

  test('live: an approval answered after the socket dropped', () async {
    final s = await gw.createSession('default');
    final turn = await gw.sendChatMessage(
      botId: 'default',
      sessionId: s.id,
      content: 'clean up #scenario:approval-terminal',
      idempotencyKey: key(),
    );
    final r = reply(turn);
    final item = await eventually(() async {
      final items = await gw.getPendingInbox();
      return items.where((i) => i.sessionId == s.id).firstOrNull;
    });
    log(
      'inbox',
      '${item.kind} "${item.summary}" risk=${item.risk} '
          'run=${item.runId} expires=${item.expiresAt}',
    );
    expect(item.runId, turn.runKey);
    // The socket drops (the phone went to the background, or the network).
    machine.socket.pause();
    await Future<void>.delayed(const Duration(seconds: 2));
    machine.socket.resume();
    final done = await gw.resolve(item.id, {'choice': 'once'});
    log('resolve', done.status);
    expect(done.status, 'resolved');
    final got = await r;
    log('reply', got.text);
    expect(got.text, contains('approval scenario finished'));
    expect(
      () => gw.resolve(item.id, {'choice': 'once'}),
      throwsA(isA<RejectedError>()),
    );
  });

  test('live: a reply that went on while the socket was away', () async {
    final s = await gw.createSession('default');
    final turn = await gw.sendChatMessage(
      botId: 'default',
      sessionId: s.id,
      content: 'take your time #scenario:slow-short',
      idempotencyKey: key(),
    );
    final r = reply(turn);
    await Future<void>.delayed(const Duration(seconds: 1));
    machine.socket.pause();
    // The reply ends while the phone is away.
    await Future<void>.delayed(const Duration(seconds: 8));
    machine.socket.resume();
    final got = await r;
    log('caught up', got.text);
    expect(got.text, contains('slow-short scenario finished'));
  });

  test('live: a photo', () async {
    final s = await gw.createSession('default');
    final turn = await gw.sendChatMessage(
      botId: 'default',
      sessionId: s.id,
      content: 'what is in this picture?',
      idempotencyKey: key(),
      images: ['data:image/png;base64,${base64.encode(tinyPng)}'],
    );
    final got = await reply(turn);
    log('photo reply', got.text);
    expect(got.done?.failed, isFalse);
  });

  test('live: a Hermes slash command', () async {
    final s = await gw.createSession('default');
    final turn = await gw.sendChatMessage(
      botId: 'default',
      sessionId: s.id,
      content: '/help',
      idempotencyKey: key(),
    );
    final got = await reply(turn);
    log(
      '/help',
      '${got.text.split('\n').first} ... (${got.text.length} chars)',
    );
    expect(got.text, isNotEmpty);
  });

  test('live: sessions, Bot Chat, settings, other chats', () async {
    final s = await gw.createSession('default');
    // Hermes lists a chat once it has a message.
    await reply(
      await gw.sendChatMessage(
        botId: 'default',
        sessionId: s.id,
        content: 'a chat to file away',
        idempotencyKey: key(),
      ),
    );
    final title = 'Live chat ${key()}';
    final renamed = await step(
      'rename',
      // Hermes keeps titles unique per bot.
      () => gw.updateSession('default', s.id, title: title, pinned: true),
    );
    log('rename', '${renamed.title} pinned=${renamed.pinned}');
    expect(renamed.title, title);
    await step(
      'archive',
      () => gw.updateSession('default', s.id, archived: true),
    );
    final archived = await step(
      'archived',
      () => gw.listArchivedSessions('default'),
    );
    expect(archived.map((a) => a.id), contains(s.id));
    await step('delete', () => gw.deleteSession('default', s.id));
    final list = await gw.listSessions('default');
    expect(list.map((x) => x.id), isNot(contains(s.id)));
    log('sessions', '${list.length} chats');

    final main1 = await gw.openBotChat('default');
    final main2 = await gw.openBotChat('default');
    log('bot chat', main1);
    expect(main1, main2);

    final settings = await step(
      'settings',
      () => client.getChatSettings(id: 'default', sid: main1),
    );
    log(
      'settings',
      '${settings.model} ${settings.bot.model} '
          '${settings.efforts}',
    );
    final put = await step(
      'put settings',
      () => client.putChatSettings(
        id: 'default',
        sid: main1,
        body: const api.ChatSettingsUpdate(
          reasoningEffort: api.ChatSettingsUpdateReasoningEffort.high,
        ),
      ),
    );
    log('put settings', 'effort=${put.reasoningEffort} model=${put.model}');
    expect(put.reasoningEffort, 'high');
    final back = await step(
      'reset settings',
      () => client.putChatSettings(
        id: 'default',
        sid: main1,
        body: const api.ChatSettingsUpdate(
          model: '',
          reasoningEffort: api.ChatSettingsUpdateReasoningEffort.field,
        ),
      ),
    );
    log('reset settings', 'effort=${back.reasoningEffort} model=${back.model}');
    final other = await client.listOtherSessions(id: 'default');
    log('other', '${other.sessions.length} hasMore=${other.hasMore}');
    final messages = await gw.listMessages();
    log('messages', '${messages.length}');
  });

  test('live: a second bot', () async {
    if (bot2 == null) {
      markTestSkipped('HERMES_BOT2 not set');
      return;
    }
    final sid = await gw.openBotChat(bot2!);
    final turn = await gw.sendChatMessage(
      botId: bot2!,
      sessionId: sid,
      content: 'hello second bot',
      idempotencyKey: key(),
    );
    final got = await reply(turn);
    log('bot2', got.text);
    expect(got.text, contains('hello second bot'));
  });
}
