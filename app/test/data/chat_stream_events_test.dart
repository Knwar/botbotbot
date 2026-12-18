import 'package:botbotbot/core/sse/sse_parser.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('chatEventFrom', () {
    test('reads the text of Hermes chat/stream assistant.delta', () {
      final e = chatEventFrom(
        const SseEvent(
          event: 'assistant.delta',
          data: '{"message_id":"msg_1","delta":"Hello there,","seq":3}',
        ),
      );
      expect(e, isA<ChatTextDelta>());
      expect((e! as ChatTextDelta).text, 'Hello there,');
    });

    test('still reads message.delta', () {
      final e = chatEventFrom(
        const SseEvent(event: 'message.delta', data: '{"delta":"hi"}'),
      );
      expect((e! as ChatTextDelta).text, 'hi');
    });

    test('reads Hermes 1.0.3 tool events by tool_name, with the preview', () {
      final started =
          chatEventFrom(
                const SseEvent(
                  event: 'tool.started',
                  data: '{"tool_name":"terminal","preview":"ls -la","args":{}}',
                ),
              )!
              as ChatToolEvent;
      expect(started.started, isTrue);
      expect(started.label, 'terminal');
      expect(started.preview, 'ls -la');

      final failed =
          chatEventFrom(
                const SseEvent(
                  event: 'tool.failed',
                  data: '{"tool_name":"terminal"}',
                ),
              )!
              as ChatToolEvent;
      expect(failed.started, isFalse);
      expect(failed.ok, isFalse);
    });

    test('thinking arrives as progress of the _thinking pseudo-tool', () {
      final e = chatEventFrom(
        const SseEvent(
          event: 'tool.progress',
          data: '{"tool_name":"_thinking","delta":"Let me check the disk."}',
        ),
      );
      expect((e! as ChatThinking).text, 'Let me check the disk.');
      expect(
        chatEventFrom(
          const SseEvent(
            event: 'tool.progress',
            data: '{"tool_name":"terminal","delta":"50%"}',
          ),
        ),
        isNull,
      );
    });

    test('run.completed carries the full reasoning of each step', () {
      final e =
          chatEventFrom(
                const SseEvent(
                  event: 'run.completed',
                  data:
                      '{"messages":[{"role":"user","content":"hi"},'
                      '{"role":"assistant","reasoning":"First, look."},'
                      '{"role":"tool","content":"x"},'
                      '{"role":"assistant","reasoning_content":"Now answer."}]}',
                ),
              )!
              as ChatDone;
      expect(e.reasoning, ['First, look.', 'Now answer.']);
    });

    test('run.cancelled ends a stopped turn, not a failed one', () {
      for (final name in ['run.cancelled', 'run.stopped']) {
        final e = chatEventFrom(SseEvent(event: name, data: '{}'))!;
        expect(e, isA<ChatDone>());
        expect((e as ChatDone).stopped, isTrue);
        expect(e.failed, isFalse);
      }
    });

    test('run.completed ends the turn', () {
      final e = chatEventFrom(
        const SseEvent(event: 'run.completed', data: '{"completed":true}'),
      );
      expect(e, isA<ChatDone>());
      expect((e! as ChatDone).failed, isFalse);
    });
  });
}
