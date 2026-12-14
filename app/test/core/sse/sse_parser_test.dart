import 'dart:convert';

import 'package:botbotbot/core/sse/sse_parser.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<SseEvent>> parseChunks(
  List<List<int>> chunks, {
  SseParser? parser,
}) => (parser ?? SseParser()).bind(Stream.fromIterable(chunks)).toList();

/// Splits [text]'s UTF-8 bytes into chunks of [size] bytes.
List<List<int>> bytesIn(String text, int size) {
  final bytes = utf8.encode(text);
  return [
    for (var i = 0; i < bytes.length; i += size)
      bytes.sublist(i, i + size > bytes.length ? bytes.length : i + size),
  ];
}

void main() {
  group('split chunks', () {
    const body =
        'id: 7\r\n'
        'event: run.delta\r\n'
        'data: {"text":"héllo → wörld 👋"}\r\n'
        '\r\n'
        'id: 8\n'
        'data: second\n'
        '\n';
    const expected = [
      SseEvent(
        event: 'run.delta',
        data: '{"text":"héllo → wörld 👋"}',
        id: '7',
      ),
      SseEvent(data: 'second', id: '8'),
    ];

    test('the whole body in one chunk', () async {
      expect(await parseChunks([utf8.encode(body)]), expected);
    });

    for (final size in [1, 2, 3, 5, 7, 13]) {
      test('every $size bytes (splits lines, CRLF pairs and UTF-8)', () async {
        expect(await parseChunks(bytesIn(body, size)), expected);
      });
    }

    test('a CR at the end of one chunk and LF at the start of the next '
        'is one line end', () async {
      final events = await parseChunks([
        utf8.encode('data: a\r'),
        utf8.encode('\ndata: b\r'),
        utf8.encode('\n\r'),
        utf8.encode('\n'),
      ]);
      expect(events, [const SseEvent(data: 'a\nb')]);
    });

    test('bare CR line ends', () async {
      expect(await SseParser.parseAll('data: x\r\rdata: y\r\r'), [
        const SseEvent(data: 'x'),
        const SseEvent(data: 'y'),
      ]);
    });
  });

  group('multi-line data', () {
    test('data lines join with \\n', () async {
      expect(
        await SseParser.parseAll(
          'data: line 1\ndata: line 2\ndata:\ndata: 4\n\n',
        ),
        [const SseEvent(data: 'line 1\nline 2\n\n4')],
      );
    });

    test('only one leading space is stripped', () async {
      expect(await SseParser.parseAll('data:  two\ndata:none\n\n'), [
        const SseEvent(data: ' two\nnone'),
      ]);
    });

    test('a "data" line with no colon adds an empty line', () async {
      expect(await SseParser.parseAll('data\ndata\n\n'), [
        const SseEvent(data: '\n'),
      ]);
    });

    test('an event with no data is not dispatched', () async {
      expect(await SseParser.parseAll('event: ping\n\nid: 3\n\n'), isEmpty);
    });

    test('a partial event at the end of the stream is discarded', () async {
      expect(await SseParser.parseAll('data: done\n\ndata: half'), [
        const SseEvent(data: 'done'),
      ]);
    });
  });

  group('comments', () {
    test('are skipped, between and inside events', () async {
      final comments = <String>[];
      final events = await parseChunks([
        utf8.encode(': ping\n\ndata: a\n: mid-event note\ndata: b\n\n:\n\n'),
      ], parser: SseParser(onComment: comments.add));
      expect(events, [const SseEvent(data: 'a\nb')]);
      expect(comments, ['ping', 'mid-event note', '']);
    });

    test('a leading BOM is dropped', () async {
      expect(await SseParser.parseAll('\uFEFFdata: x\n\n'), [
        const SseEvent(data: 'x'),
      ]);
    });

    test('unknown fields are ignored', () async {
      expect(await SseParser.parseAll('foo: bar\ndata: x\n\n'), [
        const SseEvent(data: 'x'),
      ]);
    });
  });

  group('retry field', () {
    test('sets the reconnection time', () async {
      final seen = <Duration>[];
      final parser = SseParser(onRetry: seen.add);
      final events = await parseChunks([
        utf8.encode('retry: 2500\n\ndata: x\nretry: 100\n\n'),
      ], parser: parser);
      expect(events, [const SseEvent(data: 'x')]);
      expect(seen, const [
        Duration(milliseconds: 2500),
        Duration(milliseconds: 100),
      ]);
      expect(parser.retry, const Duration(milliseconds: 100));
    });

    test('ignores a value that is not only ASCII digits', () async {
      final parser = SseParser();
      await parseChunks([
        utf8.encode('retry: 1.5\nretry: -3\nretry: 10s\nretry:\n\n'),
      ], parser: parser);
      expect(parser.retry, isNull);
    });
  });

  group('id field', () {
    test('persists across events and becomes the resume point', () async {
      final parser = SseParser(lastEventId: '41');
      final events = await parseChunks([
        utf8.encode('data: a\n\nid: 42\ndata: b\n\ndata: c\n\nid: 43\n\n'),
      ], parser: parser);
      expect(events.map((e) => e.id), ['41', '42', '42']);
      expect(parser.lastEventId, '43');
    });

    test('an id holding NUL is ignored; an empty id clears it', () async {
      final events = await SseParser.parseAll(
        'id: 1\ndata: a\n\nid: 2\u00003\ndata: b\n\nid\ndata: c\n\n',
      );
      expect(events.map((e) => e.id), ['1', '1', null]);
    });
  });
}
