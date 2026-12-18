// A session's transcript as Hermes keeps it (`GET .../hermes/api/sessions/
// {sid}/messages`, Hermes 1.0.3): `{data: [row]}`, a row carrying `role`
// (`user` | `assistant` | `tool` | `session_meta` | …), `content`,
// `timestamp` (epoch seconds), `finish_reason` (`stop` ends a turn's reply,
// `tool_calls` a step), `reasoning`, `tool_calls` (`[{function: {name,
// arguments}}]`) and, on a tool's answer, `tool_name`.
//
// A user row with attachments has `content` as OpenAI-style parts (`text`,
// `image_url` with the `data:` URL the app sent); the files it named are
// `@file:` lines at the end of its text ([splitFileReferences]).
//
// The app reads it to finish a reply whose stream it lost (the app went to the
// background mid-turn): the companion reads every turn to its end, so the
// reply is in the transcript even though the phone missed it.

import 'dart:convert';

import '../attachments/attachment.dart';

/// One tool call an assistant row asked for: its name, the start of its
/// arguments ([preview]), the arguments ([arguments], JSON text) and the
/// call's ID, which the `tool` row answering it names.
typedef TranscriptToolCall = ({
  String name,
  String? preview,
  String? arguments,
  String? id,
});

class TranscriptRow {
  const TranscriptRow({
    required this.role,
    required this.at,
    this.content = '',
    this.finishReason,
    this.reasoning,
    this.toolCalls = const [],
    this.toolName,
    this.toolCallId,
    this.images = const [],
    this.files = const [],
  });

  final String role;
  final DateTime at;
  final String content;
  final String? finishReason;
  final String? reasoning;
  final List<TranscriptToolCall> toolCalls;

  /// On a `tool` row: which tool answered, and the call it answers.
  final String? toolName;
  final String? toolCallId;

  /// Images the row carries (`image_url` parts): `data:` or `https:` URLs.
  final List<String> images;

  /// On a `user` row: the paths of the files its text names (`@file:`).
  final List<String> files;

  /// The row that ends a turn: the assistant's final answer.
  bool get endsTurn => role == 'assistant' && finishReason == 'stop';

  static TranscriptRow? fromJson(Object? json) {
    if (json is! Map) return null;
    final role = json['role'];
    final ts = json['timestamp'];
    if (role is! String || ts is! num) return null;
    final calls = <TranscriptToolCall>[];
    final raw = json['tool_calls'];
    if (raw is List) {
      for (final c in raw) {
        final f = c is Map ? c['function'] : null;
        if (f is Map && f['name'] is String) {
          final raw = f['arguments'];
          final args = raw is String
              ? raw
              : raw is Map || raw is List
              ? jsonEncode(raw)
              : null;
          final id = (c as Map)['id'];
          calls.add((
            name: f['name'] as String,
            preview: args != null && args.isNotEmpty
                ? (args.length > 200 ? '${args.substring(0, 200)}…' : args)
                : null,
            arguments: args != null && args.isNotEmpty ? args : null,
            id: id is String && id.isNotEmpty ? id : null,
          ));
        }
      }
    }
    String? str(Object? v) => v is String && v.isNotEmpty ? v : null;
    final raw0 = json['content'];
    var content = raw0 is String ? raw0 : '';
    final images = <String>[];
    if (raw0 is List) {
      final texts = <String>[];
      for (final part in raw0) {
        if (part is String) {
          texts.add(part);
          continue;
        }
        if (part is! Map) continue;
        final type = part['type'];
        if ((type == 'text' || type == 'input_text') &&
            part['text'] is String) {
          texts.add(part['text'] as String);
        } else if (type == 'image_url' || type == 'input_image') {
          final ref = part['image_url'];
          final url = ref is Map ? ref['url'] : ref;
          if (url is String && url.isNotEmpty) images.add(url);
        }
      }
      content = texts.join('\n');
    }
    var files = const <String>[];
    if (role == 'user') {
      final split = splitFileReferences(content);
      content = split.text;
      files = split.paths;
    }
    return TranscriptRow(
      role: role,
      at: DateTime.fromMicrosecondsSinceEpoch(
        (ts * 1000000).round(),
        isUtc: true,
      ),
      content: content,
      finishReason: str(json['finish_reason']),
      reasoning: str(json['reasoning']) ?? str(json['reasoning_content']),
      toolCalls: calls,
      toolName: str(json['tool_name']),
      toolCallId: str(json['tool_call_id']),
      images: images,
      files: files,
    );
  }

  /// `{data: [...]}`, oldest first; rows it cannot read are skipped.
  static List<TranscriptRow> listFromJson(Object? body) {
    final raw = body is Map ? body['data'] : body;
    if (raw is! List) return const [];
    final rows = [for (final r in raw) ?fromJson(r)];
    rows.sort((a, b) => a.at.compareTo(b.at));
    return rows;
  }
}

/// What a lost turn turned out to be.
class RecoveredTurn {
  const RecoveredTurn({required this.reply, required this.steps});

  final String reply;

  /// Its activity, in order: `(kind, label)` as [ChatRepository] stores steps.
  final List<({String kind, String label})> steps;
}

/// Finds, in [rows], the turn a reply that started at [startedAt] belongs to,
/// and its answer when Hermes has finished it (null while it has not).
///
/// The turn begins at the last `user` row at or before [startedAt] (plus
/// [skew] for the two clocks), not earlier than [startedAt] minus [window];
/// it ends at the next `user` row. Its answer is the last row that [endsTurn]
/// in that span.
({bool found, String? reply, List<TranscriptRow> span}) turnIn(
  List<TranscriptRow> rows,
  DateTime startedAt, {
  Duration skew = const Duration(seconds: 30),
  Duration window = const Duration(minutes: 3),
}) {
  final latest = startedAt.add(skew);
  final earliest = startedAt.subtract(window);
  var start = -1;
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    if (r.role != 'user') continue;
    if (r.at.isAfter(latest)) break;
    if (!r.at.isBefore(earliest)) start = i;
  }
  if (start < 0) return (found: false, reply: null, span: const []);
  var end = rows.length;
  for (var i = start + 1; i < rows.length; i++) {
    if (rows[i].role == 'user') {
      end = i;
      break;
    }
  }
  final span = rows.sublist(start + 1, end);
  final answer = span.lastWhere(
    (r) => r.endsTurn,
    orElse: () => TranscriptRow(role: '', at: startedAt),
  );
  return (
    found: true,
    reply: answer.endsTurn ? answer.content : null,
    span: span,
  );
}
