import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/repositories/chat_repository.dart';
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
}
