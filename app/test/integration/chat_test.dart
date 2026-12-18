import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/features/chat/domain/thread.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test_support/mock_companion/fixtures.dart';
import '../../test_support/mock_companion/harness.dart';

// No testWidgets here: it would install the test binding, which answers
// every real HTTP request with a fake 400.
void main() {
  late Harness h;

  Future<Harness> start({String fixture = 'chat_turn_tools'}) async {
    h = await Harness.start(fixtures: Fixtures(Fixtures.provisionalDir));
    h.mock.chatFixture = fixture;
    return h;
  }

  tearDown(() => h.dispose());

  Future<List<Message>> messages() => (h.db.select(h.db.messages)).get();

  Future<Message?> reply() async =>
      (await messages()).where((m) => m.role == 'assistant').firstOrNull;

  Map<String, Object?> pendingItem(String runId, {String kind = 'approval'}) =>
      {
        'id': 'i1',
        'botId': 'default',
        'runId': runId,
        'sessionId': 's1',
        'kind': kind,
        'promptId': 'p1',
        'summary': 'rm -rf build/',
        'payload': {'command': 'rm -rf build/'},
        'risk': 'low',
        'status': 'pending',
        'answerable': true,
        'expiresAt': DateTime.now()
            .add(const Duration(minutes: 5))
            .toUtc()
            .toIso8601String(),
        'resolution': null,
      };

  test('chat_stream: the reply streams in as Markdown with tool chips, '
      'named by X-Companion-Run-Id', () async {
    await start();
    await h.engine.connect();
    await h.engine.messages.send(
      serverId: harnessServerId,
      botId: 'default',
      sessionId: 's1',
      content: 'hi',
    );

    await Harness.until(
      () async => (await reply())?.status == MessageStatus.done,
      reason: 'reply to finish',
    );
    final r = (await reply())!;
    expect(r.content, 'Hello, **world**');
    expect(h.mock.chatTurns.single.message, 'hi');
    expect(r.runId, h.mock.chatRunKeys.single);
    expect(r.runId, 'chat:s1:1');

    // The user's own message is marked sent once the turn was accepted.
    final user = (await messages()).firstWhere((m) => m.role == 'user');
    expect(user.status, MessageStatus.sent);

    // Multi-line `data:` (pretty-printed JSON) arrived as one event each.
    final tools = turnActivity(await h.engine.chat.watchSteps(r.runId!).first)
        .items
        .whereType<ToolItem>();
    expect(tools.map((t) => (t.name, t.state)), [
      ('web search', ToolState.done),
    ]);

    // The turn is a chat-turn run, not a task: not in the run list.
    final run = (await h.engine.runs.run(r.runId!))!;
    expect(run.isChatTurn, isTrue);
    expect(run.status, RunStatus.completed);
    expect(await h.engine.runs.activeRuns(), isEmpty);
  });

  test('chat_stream: an approval raised in the turn is answered inline '
      'through the inbox item', () async {
    await start();
    await h.engine.connect();
    await h.engine.messages.send(
      serverId: harnessServerId,
      botId: 'default',
      sessionId: 's1',
      content: 'clean the build folder',
    );
    await Harness.until(
      () async => (await reply())?.status == MessageStatus.done,
      reason: 'reply to finish',
    );
    final key = h.mock.chatRunKeys.single;

    // Hermes asks; /events says so; the app fetches the inbox.
    h.mock.inboxItems.add(pendingItem(key));
    h.mock.emitEvent(1, 'approval.requested', {'runId': key, 'itemId': 'i1'});
    await Harness.until(
      () async => (await h.engine.inbox.item('i1')) != null,
      reason: 'inbox item',
    );

    // It sits inside the reply of the turn it was raised in.
    final thread = buildThread(
      messages: await messages(),
      requests: await h.engine.inbox.watchRequests('default').first,
      turns: await h.engine.chat.watchTurns('s1').first,
      sessionId: 's1',
    );
    expect(thread.whereType<RequestEntry>(), isEmpty);
    final turnEntry = thread.last as MessageEntry;
    expect(turnEntry.message.runId, key);
    expect(turnEntry.requests.single.id, 'i1');

    // Allow once: optimistic at once, then POST /inbox/i1/resolve.
    await h.engine.inbox.resolve('i1', {'choice': 'once'});
    expect((await h.engine.inbox.item('i1'))!.status, InboxStatus.resolved);
    await Harness.until(
      () async => h.mock.inboxItems.single['status'] == 'resolved',
      reason: 'resolve to reach the companion',
    );
    expect(h.mock.inboxItems.single['resolution'], {'choice': 'once'});
    await Harness.until(
      () async => (await h.engine.outbox.watchAll().first).isEmpty,
      reason: 'outbox to drain',
    );
    expect((await h.engine.inbox.item('i1'))!.status, 'resolved');
  });

  test('an unanswerable request is placed in the thread and cannot be '
      'resolved from it', () async {
    await start();
    await h.engine.connect();
    await h.engine.messages.send(
      serverId: harnessServerId,
      botId: 'default',
      sessionId: 's1',
      content: 'do it',
    );
    await Harness.until(
      () async => (await reply())?.status == MessageStatus.done,
      reason: 'reply to finish',
    );
    final item = pendingItem(h.mock.chatRunKeys.single)
      ..['status'] = 'unanswerable'
      ..['answerable'] = false;
    h.mock.inboxItems.add(item);
    h.mock.emitEvent(1, 'inbox.changed', {'itemId': 'i1'});
    await Harness.until(
      () async => (await h.engine.inbox.item('i1'))?.answerable == false,
      reason: 'unanswerable item',
    );
    final thread = buildThread(
      messages: await messages(),
      requests: await h.engine.inbox.watchRequests('default').first,
      turns: await h.engine.chat.watchTurns('s1').first,
      sessionId: 's1',
    );
    final inTurn = thread.whereType<MessageEntry>().expand((e) => e.requests);
    expect(inTurn.single.answerable, isFalse);
  });

  test('runs: a main-thread turn is a run with isChatTurn, its reply '
      'rendered from the run events', () async {
    await start();
    h.mock.chatTransport = 'runs';
    await h.engine.connect();
    expect(
      (await h.engine.servers.server(harnessServerId))?.chatTransport,
      'runs',
    );

    await h.engine.messages.send(
      serverId: harnessServerId,
      botId: 'default',
      sessionId: 's1',
      content: 'list files',
    );
    await Harness.until(
      () async => (await reply())?.status == MessageStatus.done,
      reason: 'reply to finish',
    );

    // Sent as POST v1/runs, not as a chat-stream turn.
    expect(h.mock.runInputs, {'r1': 'list files'});
    expect(h.mock.chatTurns, isEmpty);
    expect(
      h.mock.requests
          .firstWhere((r) => r.path == '/bots/default/hermes/v1/runs')
          .headers['x-hermes-session-id'],
      's1',
    );

    final run = (await h.engine.runs.run('r1'))!;
    expect(run.isChatTurn, isTrue);
    expect(run.sessionId, 's1');
    final r = (await reply())!;
    expect(r.id, ChatRepository.assistantId('r1'));
    expect(r.runId, 'r1');
    // Deltas become text, tool events chips (run.sse has two tools).
    expect(r.content, 'Found 3 files');
    final tools = turnActivity(await h.engine.chat.watchSteps('r1').first).items
        .whereType<ToolItem>();
    expect(tools.map((t) => (t.name, t.preview, t.state)), [
      ('terminal', 'ls -la', ToolState.done),
      ('read_file', 'README.md', ToolState.done),
    ]);
    // Not listed among the tasks.
    expect(await h.engine.runs.watchRuns('default').first, isEmpty);
    final user = (await messages()).firstWhere((m) => m.role == 'user');
    expect(user.status, MessageStatus.sent);
    expect(user.runId, 'r1');
  });

  test('a task started from the runs screen is sent with the main session '
      'id as X-Hermes-Session-Id', () async {
    await start();
    await h.engine.servers.upsertSession(
      const Session(
        id: 's1',
        botId: 'default',
        title: null,
        isMain: true,
        pinned: false,
        archived: false,
      ),
    );
    final main = (await h.engine.servers.mainSession('default'))!;
    await h.engine.runs.startTask(
      botId: 'default',
      sessionId: main.id,
      input: 'sweep the logs',
    );
    await h.engine.connect();
    await Harness.until(
      () async => h.mock.runInputs.isNotEmpty,
      reason: 'task to reach the companion',
    );
    expect(
      h.mock.requests
          .firstWhere((r) => r.path == '/bots/default/hermes/v1/runs')
          .headers['x-hermes-session-id'],
      's1',
    );
    // A task, not a chat turn: it is listed on the runs screen.
    expect(await h.engine.runs.watchRuns('default').first, hasLength(1));
  });

  test('first run: the bot greets once and Hermes is asked to introduce '
      'itself without a message of the user', () async {
    await start();
    await h.engine.connect();
    Future<bool> greet() => h.engine.messages.greet(
      serverId: harnessServerId,
      botId: 'default',
      sessionId: 's1',
      greeting: 'Hi, I am Hermes.',
      introPrompt: 'Introduce yourself.',
    );
    expect(await greet(), isTrue);
    expect(await greet(), isFalse);

    await Harness.until(
      () async => h.mock.chatTurns.isNotEmpty,
      reason: 'intro turn',
    );
    expect(h.mock.chatTurns.single.message, 'Introduce yourself.');
    await Harness.until(
      () async => (await messages()).any(
        (m) => m.id.startsWith('a:') && m.status == 'done',
      ),
      reason: 'intro reply',
    );
    final all = await messages();
    expect(all.where((m) => m.role == 'user'), isEmpty);
    expect(all.map((m) => m.role), containsAll(['assistant']));
    expect(
      all.where((m) => m.id == 'greeting:s1').single.content,
      'Hi, I am Hermes.',
    );
  });
}
