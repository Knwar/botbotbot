import 'dart:async';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
import 'package:botbotbot/data/repositories/messages_repository.dart';
import 'package:botbotbot/features/chat/domain/thread.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime.utc(2026, 12, 15, 18);

Map<String, Object?> row(
  String role,
  Duration at, {
  String content = '',
  String? finish,
  String? reasoning,
  List<String> tools = const [],
  String? toolName,
}) => {
  'role': role,
  'timestamp': t0.add(at).millisecondsSinceEpoch / 1000,
  'content': content,
  'finish_reason': finish,
  'reasoning': reasoning,
  'tool_calls': tools.isEmpty
      ? null
      : [
          for (final t in tools)
            {
              'function': {'name': t, 'arguments': '{"command":"ls"}'},
            },
        ],
  'tool_name': toolName,
};

List<TranscriptRow> transcript(List<Map<String, Object?>> rows) =>
    TranscriptRow.listFromJson({'data': rows});

void main() {
  group('turnIn', () {
    final rows = transcript([
      row('user', const Duration(minutes: -10), content: 'earlier'),
      row(
        'assistant',
        const Duration(minutes: -9),
        content: 'old',
        finish: 'stop',
      ),
      row('user', const Duration(seconds: -4), content: 'find jobs'),
      row(
        'assistant',
        const Duration(seconds: 5),
        content: 'Looking',
        finish: 'tool_calls',
        reasoning: 'I should search.',
        tools: ['web_search'],
      ),
      row(
        'tool',
        const Duration(seconds: 9),
        content: '{}',
        toolName: 'web_search',
      ),
      row(
        'assistant',
        const Duration(seconds: 20),
        content: 'Found 3.',
        finish: 'stop',
      ),
    ]);

    test('finds the turn that started with the reply, and its answer', () {
      final t = turnIn(rows, t0);
      expect(t.found, isTrue);
      expect(t.reply, 'Found 3.');
      expect(t.span, hasLength(3));
    });

    test('has no answer while Hermes is still working', () {
      final t = turnIn(rows.sublist(0, 5), t0);
      expect(t.found, isTrue);
      expect(t.reply, isNull);
    });

    test('does not take an older turn for a reply that is not there yet', () {
      expect(turnIn(rows.sublist(0, 2), t0).found, isFalse);
    });

    test('a recovered turn keeps its thoughts and tools in order', () {
      final t = turnIn(rows, t0);
      final r = recoveredTurn(t.reply!, t.span);
      expect(r.steps.map((s) => s.kind), [
        ChatStepKind.reasoningInPlace,
        ChatStepKind.toolStarted,
        ChatStepKind.toolCompleted,
      ]);
    });
  });

  test('activity pairs each answer with its call, with time taken', () {
    final steps = activitySteps(
      TranscriptRow.listFromJson({
        'data': [
          {
            'role': 'assistant',
            'timestamp': t0.millisecondsSinceEpoch / 1000,
            'tool_calls': [
              {
                'id': 'c1',
                'function': {
                  'name': 'terminal',
                  'arguments': '{"command":"ls"}',
                },
              },
              {
                'id': 'c2',
                'function': {'name': 'web_search', 'arguments': '{"q":"x"}'},
              },
            ],
          },
          {
            'role': 'tool',
            'timestamp':
                t0.add(const Duration(seconds: 2)).millisecondsSinceEpoch /
                1000,
            'tool_call_id': 'c2',
            'content': 'results',
          },
          {
            'role': 'tool',
            'timestamp':
                t0.add(const Duration(seconds: 3)).millisecondsSinceEpoch /
                1000,
            'tool_call_id': 'c1',
            'tool_name': 'terminal',
            'content': 'a b',
          },
        ],
      }),
    );
    final a = turnActivity([
      for (final (i, s) in steps.indexed)
        RunStep(runId: 'r', seq: i, kind: s.kind, label: s.label, at: t0),
    ]);
    final tools = a.items.whereType<ToolItem>().toList();
    expect(tools.map((t) => (t.name, t.args, t.output, t.duration, t.state)), [
      (
        'terminal',
        '{"command":"ls"}',
        'a b',
        const Duration(seconds: 3),
        ToolState.done,
      ),
      (
        'web_search',
        '{"q":"x"}',
        'results',
        const Duration(seconds: 2),
        ToolState.done,
      ),
    ]);
  });

  group('ChatRepository', () {
    late AppDatabase db;
    late ChatRepository chat;
    var now = t0;
    setUp(() {
      now = t0;
      db = AppDatabase(NativeDatabase.memory());
      chat = ChatRepository(db, clock: () => now);
    });
    tearDown(() => db.close());

    Future<Message> reply(String runId) =>
        (db.select(db.messages)
              ..where((m) => m.id.equals(ChatRepository.assistantId(runId))))
            .getSingle();

    test(
      'a cut stream leaves the reply for recovery, which finishes it',
      () async {
        final events = StreamController<ChatStreamEvent>();
        final recording = chat.record(
          ChatTurn(runKey: 'r1', events: events.stream),
          botId: 'default',
          sessionId: 's1',
        );
        events
          ..add(const ChatTextDelta('Look'))
          ..add(const ChatThinking('hmm'))
          ..addError(Exception('connection closed'));
        await events.close();
        expect(await recording, isTrue);
        expect((await reply('r1')).status, MessageStatus.streaming);
        expect((await chat.lostTurns()).single.runId, 'r1');

        now = t0.add(const Duration(minutes: 2));
        await chat.applyRecovered(
          'r1',
          const RecoveredTurn(
            reply: 'Found 3.',
            steps: [
              (kind: ChatStepKind.reasoningInPlace, label: 'full thought'),
            ],
          ),
        );
        final done = await reply('r1');
        expect(done.status, MessageStatus.done);
        expect(done.content, 'Found 3.');
        // Placed at its end, below anything that arrived while it ran.
        expect(done.createdAt.isAtSameMomentAs(now), isTrue);
        final steps = await chat.watchSteps('r1').first;
        expect(steps.map((s) => s.label), ['full thought']);
        expect(await chat.lostTurns(), isEmpty);
      },
    );

    test('lost turns past the max age are marked interrupted', () async {
      await chat.begin(
        runId: 'r1',
        botId: 'default',
        sessionId: 's1',
        viaStream: true,
      );
      now = t0.add(const Duration(minutes: 10));
      await chat.settleOrphans(maxAge: const Duration(minutes: 30));
      expect((await reply('r1')).status, MessageStatus.streaming);
      now = t0.add(const Duration(minutes: 31));
      await chat.settleOrphans(maxAge: const Duration(minutes: 30));
      expect((await reply('r1')).status, MessageStatus.failed);
    });
  });

  test('a streaming reply is shown after messages that arrived meanwhile', () {
    Message m(String id, String role, String status, Duration at) => Message(
      id: id,
      sessionId: 's1',
      role: role,
      content: id,
      status: status,
      createdAt: t0.add(at),
    );
    final thread = buildThread(
      messages: [
        m('u1', 'user', MessageStatus.sent, Duration.zero),
        m(
          'a:r1',
          'assistant',
          MessageStatus.streaming,
          const Duration(seconds: 1),
        ),
        m('bot:7', 'assistant', MessageStatus.done, const Duration(seconds: 5)),
      ],
      requests: const [],
      turns: const [],
      sessionId: 's1',
    );
    expect(
      [for (final e in thread) (e as MessageEntry).message.id],
      ['u1', 'bot:7', 'a:r1'],
    );
  });
}
