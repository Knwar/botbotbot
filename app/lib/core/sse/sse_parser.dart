import 'dart:async';
import 'dart:convert';

/// One dispatched server-sent event.
class SseEvent {
  const SseEvent({this.event = 'message', required this.data, this.id});

  /// The `event:` field; `message` when absent.
  final String event;

  /// The `data:` lines joined with `\n`.
  final String data;

  /// The last event ID in force when this event was dispatched (the stream's
  /// resume point), or null if none was ever set.
  final String? id;

  @override
  bool operator ==(Object other) =>
      other is SseEvent &&
      other.event == event &&
      other.data == data &&
      other.id == id;

  @override
  int get hashCode => Object.hash(event, data, id);

  @override
  String toString() => 'SseEvent(event: $event, id: $id, data: $data)';
}

/// Parses a `text/event-stream` body as the HTML Living Standard's
/// "event stream interpretation" defines it.
///
/// - Bytes may arrive split anywhere: inside a line, a `\r\n` pair or a UTF-8
///   sequence.
/// - Lines end with `\r\n`, `\n` or `\r`; a leading BOM is dropped.
/// - Several `data:` lines join with `\n`; an event with no data is not
///   dispatched.
/// - Lines starting with `:` are comments (heartbeats) and are skipped;
///   [onComment] sees them.
/// - `id:` sets the last event ID (kept across events; ignored if it holds
///   NUL); `retry:` with only digits sets [retry] and calls [onRetry].
/// - A partial event at the end of the stream is discarded.
class SseParser extends StreamTransformerBase<List<int>, SseEvent> {
  SseParser({this.lastEventId, this.onRetry, this.onComment});

  /// The resume point: updated by every `id:` field.
  String? lastEventId;

  /// The reconnection time the server asked for, if any.
  Duration? retry;

  final void Function(Duration retry)? onRetry;
  final void Function(String comment)? onComment;

  @override
  Stream<SseEvent> bind(Stream<List<int>> stream) {
    return Stream<SseEvent>.eventTransformed(
      stream
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter()),
      (sink) => _LineSink(this, sink),
    );
  }

  /// Parses a whole body at once (tests, fixtures).
  static Future<List<SseEvent>> parseAll(String body) =>
      SseParser().bind(Stream.value(utf8.encode(body))).toList();
}

class _LineSink implements EventSink<String> {
  _LineSink(this._parser, this._out);

  final SseParser _parser;
  final EventSink<SseEvent> _out;

  bool _first = true;
  String _event = '';
  final StringBuffer _data = StringBuffer();
  bool _hasData = false;

  static final _digits = RegExp(r'^\d+$');

  @override
  void add(String line) {
    if (_first) {
      _first = false;
      if (line.startsWith('\uFEFF')) line = line.substring(1);
    }
    if (line.isEmpty) return _dispatch();
    if (line.startsWith(':')) {
      _parser.onComment?.call(line.substring(1).trimLeft());
      return;
    }
    final colon = line.indexOf(':');
    final String field;
    var value = '';
    if (colon < 0) {
      field = line;
    } else {
      field = line.substring(0, colon);
      value = line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);
    }
    switch (field) {
      case 'event':
        _event = value;
      case 'data':
        if (_hasData) _data.write('\n');
        _data.write(value);
        _hasData = true;
      case 'id':
        if (!value.contains('\u0000')) {
          _parser.lastEventId = value.isEmpty ? null : value;
        }
      case 'retry':
        if (_digits.hasMatch(value)) {
          final retry = Duration(milliseconds: int.parse(value));
          _parser.retry = retry;
          _parser.onRetry?.call(retry);
        }
      default:
      // Unknown fields are ignored.
    }
  }

  void _dispatch() {
    if (_hasData) {
      _out.add(
        SseEvent(
          event: _event.isEmpty ? 'message' : _event,
          data: _data.toString(),
          id: _parser.lastEventId,
        ),
      );
    }
    _event = '';
    _data.clear();
    _hasData = false;
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _out.addError(error, stackTrace);

  @override
  void close() => _out.close();
}
