import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
import 'package:botbotbot/data/repositories/runs_repository.dart';
import 'package:botbotbot/features/chat/domain/thread.dart';
import 'package:flutter_test/flutter_test.dart';

RunStep _s(int seq, String kind, String label) =>
    RunStep(runId: 'r', seq: seq, kind: kind, label: label, at: DateTime(2026));

void main() {
  test('tools pair up by name and keep what they were asked', () {
    final a = turnActivity([
      _s(1, ChatStepKind.thinking, 'Check the disk first.'),
      _s(
        2,
        ChatStepKind.toolStarted,
        toolStepLabel('terminal', preview: 'df -h'),
      ),
      _s(3, ChatStepKind.toolCompleted, toolStepLabel('terminal')),
      _s(4, ChatStepKind.toolStarted, toolStepLabel('web_search')),
      _s(5, ChatStepKind.toolFailed, toolStepLabel('web_search')),
    ]);
    expect(a.hasThinking, isTrue);
    expect(a.toolCount, 2);
    expect(a.current, isNull);
    final tools = a.items.whereType<ToolItem>().toList();
    expect(tools.map((t) => (t.name, t.preview, t.state)), [
      ('terminal', 'df -h', ToolState.done),
      ('web_search', null, ToolState.failed),
    ]);
  });

  test('a tool still running is the current one', () {
    final a = turnActivity([
      _s(1, ChatStepKind.toolStarted, toolStepLabel('read_file')),
    ]);
    expect(a.current?.name, 'read_file');
  });

  test('full reasoning replaces the streamed previews, one for one', () {
    final a = turnActivity([
      _s(1, ChatStepKind.thinking, 'Check the di'),
      _s(2, ChatStepKind.toolStarted, toolStepLabel('terminal')),
      _s(3, ChatStepKind.toolCompleted, toolStepLabel('terminal')),
      _s(4, ChatStepKind.thinking, 'Now answ'),
      _s(5, ChatStepKind.reasoning, 'Check the disk first, then answer.'),
      _s(6, ChatStepKind.reasoning, 'Now answer with the numbers.'),
    ]);
    final thoughts = a.items.whereType<ThoughtItem>().toList();
    expect(thoughts.map((t) => (t.text, t.full)), [
      ('Check the disk first, then answer.', true),
      ('Now answer with the numbers.', true),
    ]);
    expect(a.items[1], isA<ToolItem>());
  });

  test('reasoning without previews still shows, before the tools', () {
    final a = turnActivity([
      _s(1, ChatStepKind.toolStarted, toolStepLabel('terminal')),
      _s(2, ChatStepKind.toolCompleted, toolStepLabel('terminal')),
      _s(3, ChatStepKind.reasoning, 'Thought it through.'),
    ]);
    expect(a.items.first, isA<ThoughtItem>());
  });

  test('rows stored before the activity change still read', () {
    final a = turnActivity([
      _s(1, ChatStepKind.toolStarted, 'web search'),
      _s(2, ChatStepKind.toolCompleted, 'web search'),
      _s(3, ChatStepKind.toolStarted, 'tool.started'),
    ]);
    final tools = a.items.whereType<ToolItem>().toList();
    expect(tools.first.name, 'web search');
    expect(tools.first.state, ToolState.done);
    expect(tools.last.name, 'tool');
  });

  test('a tool keeps its arguments, output and duration', () {
    final at = DateTime(2026);
    final a = turnActivity([
      RunStep(
        runId: 'r',
        seq: 1,
        kind: ChatStepKind.toolStarted,
        label: toolStepLabel('terminal', args: '{"command":"ls"}'),
        at: at,
      ),
      RunStep(
        runId: 'r',
        seq: 2,
        kind: ChatStepKind.toolCompleted,
        label: toolStepLabel('terminal', output: 'a b'),
        at: at.add(const Duration(milliseconds: 1500)),
      ),
      RunStep(
        runId: 'r',
        seq: 3,
        kind: ChatStepKind.toolStarted,
        label: toolStepLabel('web_search'),
        at: at,
      ),
      RunStep(
        runId: 'r',
        seq: 4,
        kind: ChatStepKind.toolCompleted,
        label: toolStepLabel(
          'web_search',
          duration: const Duration(seconds: 4),
        ),
        at: at,
      ),
    ]);
    final tools = a.items.whereType<ToolItem>().toList();
    expect(tools.map((t) => (t.args, t.output, t.duration)), [
      ('{"command":"ls"}', 'a b', const Duration(milliseconds: 1500)),
      (null, null, const Duration(seconds: 4)),
    ]);
  });

  test('tool results fill the tools in order, and add ones not seen', () {
    final a = turnActivity([
      _s(1, ChatStepKind.toolStarted, toolStepLabel('terminal')),
      _s(2, ChatStepKind.toolStarted, toolStepLabel('terminal')),
      _s(3, ChatStepKind.toolCompleted, toolStepLabel('terminal')),
      _s(
        4,
        ChatStepKind.toolResult,
        toolStepLabel('terminal', args: '{"command":"a"}', output: '1'),
      ),
      _s(
        5,
        ChatStepKind.toolResult,
        toolStepLabel('terminal', args: '{"command":"b"}', output: '2'),
      ),
      _s(6, ChatStepKind.toolResult, toolStepLabel('read_file', output: 'x')),
    ]);
    final tools = a.items.whereType<ToolItem>().toList();
    expect(tools.map((t) => (t.name, t.args, t.output, t.state)), [
      ('terminal', '{"command":"a"}', '1', ToolState.done),
      ('terminal', '{"command":"b"}', '2', ToolState.done),
      ('read_file', null, 'x', ToolState.done),
    ]);
  });

  test('an old plain-text label still reads as a tool name', () {
    expect(toolStepOf('terminal').name, 'terminal');
    expect(toolStepOf('terminal').output, isNull);
  });

  test('a chat turn on the runs stream keeps tool output and timing', () {
    final started = chatRunStepFor('tool.started', {
      'tool': 'terminal',
      'preview': 'ls',
    })!;
    final done = chatRunStepFor('tool.completed', {
      'tool': 'terminal',
      'duration': 1.25,
      'preview': 'a b',
    })!;
    final failed = chatRunStepFor('tool.completed', {
      'tool': 'web_search',
      'error': true,
    })!;
    final thought = chatRunStepFor('reasoning.available', {'text': ' Hmm. '})!;
    expect(started.kind, ChatStepKind.toolStarted);
    expect(toolStepOf(started.label).preview, 'ls');
    expect(done.kind, ChatStepKind.toolCompleted);
    expect(toolStepOf(done.label).output, 'a b');
    expect(toolStepOf(done.label).duration, const Duration(milliseconds: 1250));
    expect(failed.kind, ChatStepKind.toolFailed);
    expect((thought.kind, thought.label), (ChatStepKind.thinking, 'Hmm.'));
  });
}
