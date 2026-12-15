import 'dart:convert';

/// An inbox item's `payload`, read tolerantly: the companion's inbox
/// normaliser is not final, so unknown shapes degrade to showing nothing
/// rather than failing.
///
/// The companion copies Hermes's request fields flat into `payload`
/// (companion/src/events/normaliser.ts `payloadOf`). Approval:
/// `{command, description, choices, prompt_id, ...}` (its `choices` are
/// Hermes's answer options, not shown). `{inputs: {label: value}}` is also
/// read, for sources that send it.
/// Clarify: `{question: "...", choices: ["a", {id, label}]}`.
class InboxPayload {
  const InboxPayload({
    this.inputs = const [],
    this.question,
    this.choices = const [],
    this.description,
  });

  /// Hermes's reason for an approval, when it gave one.
  final String? description;

  /// Label/value pairs; a null label means the command input.
  final List<({String? label, String value})> inputs;
  final String? question;
  final List<({String id, String label})> choices;

  factory InboxPayload.parse(String json) {
    Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      return const InboxPayload();
    }
    if (decoded is! Map) return const InboxPayload();
    final inputs = <({String? label, String value})>[];
    final raw = decoded['inputs'];
    if (raw is Map) {
      for (final e in raw.entries) {
        inputs.add((label: e.key.toString(), value: _text(e.value)));
      }
    }
    final command = decoded['command'];
    if (command is String && command.isNotEmpty) {
      inputs.insert(0, (label: null, value: command));
    }
    final choices = <({String id, String label})>[];
    final rawChoices = decoded['choices'];
    if (rawChoices is List) {
      for (final c in rawChoices) {
        if (c is String) {
          choices.add((id: c, label: c));
        } else if (c is Map && c['id'] != null) {
          choices.add((
            id: c['id'].toString(),
            label: (c['label'] ?? c['id']).toString(),
          ));
        }
      }
    }
    final q = decoded['question'];
    return InboxPayload(
      inputs: inputs,
      description:
          decoded['description'] is String &&
              (decoded['description'] as String).isNotEmpty
          ? decoded['description'] as String
          : null,
      question: q is String && q.isNotEmpty ? q : null,
      choices: choices,
    );
  }

  static String _text(Object? v) =>
      v is String ? v : (v == null ? '' : jsonEncode(v));
}
