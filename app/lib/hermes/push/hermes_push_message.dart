import 'dart:convert';

import '../backend/tasks/hermes_json.dart';
import 'push_pairing_store.dart';
import 'sealed_preview.dart';

/// What a push from Hermes is about: the sealed `hermes.kind` for the ones
/// our plugin adds (`failure`, `pairing`) and the app's own test, else the
/// connector's public `kind`.
enum HermesPushKind {
  approval,

  /// A question (`clarify`); answered with text when `answer_mode` is
  /// `text`.
  clarify,

  /// Other waits on the user: `input`, `sudo`, `secret`. Answered in the
  /// app only.
  input,

  /// A finished reply.
  reply,

  /// A scheduled task's or a webhook's result (or a task's failure notice).
  delivery,

  /// Hermes restarting or back.
  system,

  /// A reply that failed (our plugin; the connector's `turn_error` too).
  failure,

  /// Someone asked to talk to a bot on a chat app (our plugin).
  pairing,

  /// Out of credits.
  credits,

  /// The app's own test notification.
  test;

  static HermesPushKind of(String? sealed, String? public) {
    switch (sealed) {
      case 'failure':
        return failure;
      case 'pairing':
        return pairing;
      case 'test':
        return test;
    }
    return switch (public) {
      'approval' => approval,
      'clarify' => clarify,
      'input' || 'sudo' || 'secret' => input,
      'reply' => reply,
      'system' => system,
      'turn_error' => failure,
      'credits' => credits,
      _ => delivery,
    };
  }

  /// Waits on the user (the approvals channel, high importance).
  bool get waitsOnYou =>
      this == approval ||
      this == clarify ||
      this == input ||
      this == failure ||
      this == pairing;
}

/// A push from Hermes's mobile connector as our relay forwarded it to this
/// phone's UnifiedPush endpoint: the connector's body plus
/// `relay: {v, install_id, fit}`. [open] finds the bot's pairing by
/// `install_id` and opens the sealed preview with its preview key.
class HermesPushMessage {
  const HermesPushMessage({
    required this.kind,
    required this.address,
    required this.bot,
    required this.opened,
    this.title,
    this.subtitle,
    this.body,
    this.sessionId,
    this.requestId,
    this.questionId,
    this.answerMode,
    this.platform,
    this.source,
    this.threadId,
    this.eventId,
    this.issuedAt,
  });

  final HermesPushKind kind;

  /// The machine and the bot the push came for (from the pairing).
  final String address;
  final String bot;

  /// Whether the sealed preview opened. When not (the relay sent a
  /// `minimal` fit, or Hermes could not seal), only the kind and session id
  /// are known and the app shows its own words.
  final bool opened;
  final String? title;
  final String? subtitle;
  final String? body;
  final String? sessionId;

  /// The prompt id an approval or question is answered with.
  final String? requestId;
  final String? questionId;

  /// `text`: the question takes a typed answer.
  final String? answerMode;
  final String? platform;
  final String? source;

  /// A bot's turn in a group room (`bot_room`). The push names the bot's own
  /// session in the room, not the room.
  bool get fromRoom => platform == 'bot_room' || source == 'bot_room';

  /// The connector's thread (a chat, or a scheduled task's deliveries).
  final String? threadId;
  final String? eventId;
  final DateTime? issuedAt;

  /// A question that can be answered from the notification.
  bool get answersWithText =>
      kind == HermesPushKind.clarify && answerMode == 'text';

  /// True for a relay message (it carries `relay.install_id`), so a
  /// push of the old companion server is never read as one.
  static bool looksLike(Object? json) =>
      json is Map &&
      json['relay'] is Map &&
      str((json['relay'] as Map)['install_id']) != null;

  /// Reads [bytes] as a relay message; null when it is not one, or no
  /// pairing on this phone has its install id.
  static Future<HermesPushMessage?> open(
    List<int> bytes,
    PushPairingStore store,
  ) async {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
    if (!looksLike(json)) return null;
    final m = obj(json);
    final installId = str(obj(m['relay'])['install_id'])!;
    final pairing = await store.byInstallId(installId);
    if (pairing == null) return null;
    return fromJson(m, pairing);
  }

  /// [m] (a relay message) for [pairing].
  static HermesPushMessage fromJson(
    Map<String, Object?> m,
    PushPairing pairing,
  ) {
    final public = obj(m['hermes']);
    final sealed = obj(public['sealed']);
    final data = str(sealed['data']);
    final plain = data == null || sealed['v'] != 1
        ? null
        : SealedPreview.open(
            data: data,
            previewKey: pairing.previewKey,
            installId: pairing.installId,
          );
    final p = plain ?? const <String, Object?>{};
    final h = obj(p['hermes']);
    final issued = integer(p['issued_at']);
    return HermesPushMessage(
      kind: HermesPushKind.of(str(h['kind']), str(m['kind'])),
      address: pairing.address,
      bot: str(h['profile']) ?? pairing.bot,
      opened: plain != null,
      title: str(p['title']),
      subtitle: str(p['subtitle']),
      body: str(p['body']),
      sessionId: str(h['session_id']) ?? str(public['session_id']),
      requestId: str(h['request_id']),
      questionId: str(h['question_id']),
      answerMode: str(h['answer_mode']),
      platform: str(h['platform']),
      source: str(h['source']) ?? str(public['source']),
      threadId: str(p['thread_id']),
      eventId: str(public['event_id']),
      issuedAt: issued == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(issued * 1000, isUtc: true),
    );
  }
}
