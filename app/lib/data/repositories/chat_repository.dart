import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';
import 'messages_repository.dart';
import 'runs_repository.dart';

/// Step kinds the chat thread reads (§8 "chat").
abstract final class ChatStepKind {
  static const delta = 'message.delta';

  /// Label: `{"n": tool name, "p": preview?}` (older rows: a bare label).
  static const toolStarted = 'tool.started';

  /// Label: `{"n": tool name, "o": output?, "d": seconds?}`.
  static const toolCompleted = 'tool.completed';
  static const toolFailed = 'tool.failed';

  /// Label: `{"n": tool name, "a": arguments?, "o": output?}`: one tool's
  /// call and answer from the turn's transcript, stored when it completed.
  /// It fills in the tool of that name in the same place among the tools.
  static const toolResult = 'tool.result';

  /// Label: the first part of one step's reasoning, as it streamed.
  static const thinking = 'thinking';

  /// Label: one step's full reasoning, stored when the turn completed.
  static const reasoning = 'reasoning';

  /// Label: one step's full reasoning, in its place among the tools (a turn
  /// recovered from Hermes's transcript, which has no streamed previews).
  static const reasoningInPlace = 'reasoning.step';

  /// What a turn's activity (thinking and tools) is made of.
  static const activity = [
    toolStarted,
    toolCompleted,
    toolFailed,
    toolResult,
    thinking,
    reasoning,
    reasoningInPlace,
  ];
}

/// How much of a tool's arguments and output a step keeps.
const toolArgsMaxChars = 4000;
const toolOutputMaxChars = 12000;

String? _cut(String? s, int max) => s == null || s.isEmpty
    ? null
    : s.length > max
    ? '${s.substring(0, max)}…'
    : s;

/// The label of a tool step: its name, and what is known of it (what it
/// was asked, its arguments, its output, how long it took).
String toolStepLabel(
  String name, {
  String? preview,
  String? args,
  String? output,
  Duration? duration,
}) => jsonEncode({
  'n': name,
  'p': ?preview,
  'a': ?_cut(args, toolArgsMaxChars),
  'o': ?_cut(output, toolOutputMaxChars),
  'd': ?(duration == null ? null : duration.inMilliseconds / 1000),
});

/// The text of a delta event's data, if it carries one.
String? deltaTextOf(Map<String, Object?> data) {
  final t = data['delta'] ?? data['text'] ?? data['content'];
  return t is String && t.isNotEmpty ? t : null;
}

/// The assistant half of the main thread (spec §8 "chat").
///
/// A turn's reply is one assistant message `a:<runId>`, tied to a `runs` row
/// with `isChatTurn`: under `chat_stream` the row is named by the
/// `X-Companion-Run-Id` header, under `runs` by the run's ID. Tool chips are
/// `run_steps` of the turn; reply text under `runs` is the delta steps joined
/// in order, so replaying a run stream never doubles it.
class ChatRepository {
  ChatRepository(this._db, {DateTime Function()? clock, Uuid? uuid})
    : _now = clock ?? DateTime.now,
      _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final DateTime Function() _now;
  final Uuid _uuid;

  static String assistantId(String runId) => 'a:$runId';

  /// Stored in `runs.title` of a turn the app reads from the chat stream
  /// itself (not a run it can reattach to).
  static const streamTurn = 'chat_stream';

  final _live = <String>{};

  /// The activity of a turn (thinking and tools), in order.
  Stream<List<RunStep>> watchSteps(String runId) =>
      (_db.select(_db.runSteps)
            ..where(
              (s) => s.runId.equals(runId) & s.kind.isIn(ChatStepKind.activity),
            )
            ..orderBy([(s) => OrderingTerm.asc(s.seq)]))
          .watch();

  /// The chat turns of [sessionId], so inbox items can be placed in the
  /// thread by `runId`.
  Stream<List<Run>> watchTurns(String sessionId) =>
      (_db.select(_db.runs)..where(
            (r) => r.sessionId.equals(sessionId) & r.isChatTurn.equals(true),
          ))
          .watch();

  /// Starts the reply of a turn: the run row and an empty streaming message.
  Future<void> begin({
    required String runId,
    required String botId,
    required String sessionId,
    bool viaStream = false,
  }) async {
    await _db
        .into(_db.runs)
        .insert(
          RunsCompanion.insert(
            runId: runId,
            botId: botId,
            sessionId: Value(sessionId),
            status: RunStatus.running,
            isChatTurn: const Value(true),
            title: Value(viaStream ? streamTurn : null),
            startedAt: _now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await ensureReply(runId, sessionId);
  }

  /// The reply message of [runId], created empty and `streaming` if missing.
  Future<void> ensureReply(String runId, String? sessionId) => _db
      .into(_db.messages)
      .insert(
        MessagesCompanion.insert(
          id: assistantId(runId),
          sessionId: sessionId ?? '',
          role: 'assistant',
          content: '',
          status: MessageStatus.streaming,
          createdAt: _now(),
          runId: Value(runId),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// Follows one accepted chat-stream turn to its end and stores it.
  ///
  /// Returns true when the stream was cut before the turn ended (the app went
  /// to the background, the network dropped): the reply stays `streaming`,
  /// and [lostTurns] lists it until the transcript finishes it.
  Future<bool> record(
    ChatTurn turn, {
    required String botId,
    required String sessionId,
  }) async {
    final runId = turn.runKey ?? 'chat:$sessionId:${_uuid.v4()}';
    await begin(
      runId: runId,
      botId: botId,
      sessionId: sessionId,
      viaStream: true,
    );
    _live.add(runId);
    var seq = 0;
    var ended = false;
    try {
      await for (final e in turn.events) {
        switch (e) {
          case ChatTextDelta(:final text):
            await _db.customUpdate(
              'UPDATE messages SET content = content || ? WHERE id = ?',
              variables: [
                Variable<String>(text),
                Variable<String>(assistantId(runId)),
              ],
              updates: {_db.messages},
            );
          case ChatToolEvent(
            :final started,
            :final label,
            :final ok,
            :final preview,
            :final args,
          ):
            await _step(
              runId,
              ++seq,
              started
                  ? ChatStepKind.toolStarted
                  : ok
                  ? ChatStepKind.toolCompleted
                  : ChatStepKind.toolFailed,
              started
                  ? toolStepLabel(label, preview: preview, args: args)
                  : toolStepLabel(label, output: preview),
            );
          case ChatThinking(:final text):
            await _step(runId, ++seq, ChatStepKind.thinking, text);
          case ChatDone(
            :final failed,
            :final stopped,
            :final reasoning,
            :final tools,
          ):
            ended = true;
            for (final r in reasoning) {
              await _step(runId, ++seq, ChatStepKind.reasoning, r);
            }
            for (final t in tools) {
              await _step(
                runId,
                ++seq,
                ChatStepKind.toolResult,
                toolStepLabel(t.name, args: t.args, output: t.output),
              );
            }
            await finish(runId, failed: failed, stopped: stopped);
        }
      }
      // The stream closed without saying why: take what arrived as the reply.
      if (!ended) await finish(runId);
      return false;
    } on Object {
      // Cut mid-reply. The companion still reads the turn to its end, so
      // Hermes's transcript will have the answer: leave it to recovery.
      return !ended;
    } finally {
      _live.remove(runId);
    }
  }

  Future<void> _step(String runId, int seq, String kind, String label) => _db
      .into(_db.runSteps)
      .insert(
        RunStepsCompanion.insert(
          runId: runId,
          seq: seq,
          kind: kind,
          label: label,
          at: _now(),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// Ends a turn's reply: `done`, `failed` when it was cut or errored, or
  /// `stopped` when the user stopped it (what streamed until then stays).
  ///
  /// The reply is placed at its end (`createdAt` becomes now): it was shown
  /// last while it streamed, so it stays below anything that arrived
  /// meanwhile instead of jumping back up.
  Future<void> finish(
    String runId, {
    bool failed = false,
    bool stopped = false,
  }) async {
    await (_db.update(_db.messages)..where(
          (m) =>
              m.id.equals(assistantId(runId)) &
              m.status.equals(MessageStatus.streaming),
        ))
        .write(
          MessagesCompanion(
            status: Value(
              stopped
                  ? MessageStatus.stopped
                  : failed
                  ? MessageStatus.failed
                  : MessageStatus.done,
            ),
            createdAt: Value(_now()),
          ),
        );
    final run = await (_db.select(
      _db.runs,
    )..where((r) => r.runId.equals(runId))).getSingleOrNull();
    if (run != null && !RunStatus.isTerminal(run.status)) {
      await (_db.update(_db.runs)..where((r) => r.runId.equals(runId))).write(
        RunsCompanion(
          status: Value(
            stopped
                ? RunStatus.stopped
                : failed
                ? RunStatus.failed
                : RunStatus.completed,
          ),
          endedAt: Value(_now()),
        ),
      );
    }
  }

  /// Whether the reply of [runId] is being read from its stream now.
  bool isLive(String runId) => _live.contains(runId);

  /// Rebuilds a `runs`-transport reply from its stored delta steps.
  Future<void> syncRunText(String runId, {String? fallback}) async {
    final deltas =
        await (_db.select(_db.runSteps)
              ..where(
                (s) =>
                    s.runId.equals(runId) & s.kind.equals(ChatStepKind.delta),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.seq)]))
            .get();
    var text = deltas.map((s) => s.label).join();
    if (text.isEmpty && fallback != null) text = fallback;
    await (_db.update(_db.messages)
          ..where((m) => m.id.equals(assistantId(runId))))
        .write(MessagesCompanion(content: Value(text)));
  }

  /// Chat-stream replies still `streaming` that nobody is reading (the
  /// stream was cut, or the app was closed): their run row, oldest first.
  Future<List<Run>> lostTurns() async {
    final open = await (_db.select(
      _db.messages,
    )..where((m) => m.status.equals(MessageStatus.streaming))).get();
    final lost = <Run>[];
    for (final m in open) {
      final id = m.runId;
      if (id == null || _live.contains(id)) continue;
      final run = await (_db.select(
        _db.runs,
      )..where((r) => r.runId.equals(id))).getSingleOrNull();
      if (run != null && run.title == streamTurn) lost.add(run);
    }
    lost.sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return lost;
  }

  /// Finishes a lost turn from Hermes's transcript: its text is the answer,
  /// its activity is rebuilt from the turn's rows (what streamed before the
  /// cut is replaced, so nothing is doubled).
  Future<void> applyRecovered(String runId, RecoveredTurn turn) async {
    await _db.transaction(() async {
      await (_db.delete(_db.runSteps)..where(
            (s) => s.runId.equals(runId) & s.kind.isIn(ChatStepKind.activity),
          ))
          .go();
      var seq = 0;
      for (final step in turn.steps) {
        await _step(runId, ++seq, step.kind, step.label);
      }
      await (_db.update(_db.messages)
            ..where((m) => m.id.equals(assistantId(runId))))
          .write(MessagesCompanion(content: Value(turn.reply)));
      await finish(runId);
    });
  }

  /// Lost turns older than [maxAge] that recovery could not finish: marked
  /// failed ("This reply was interrupted"). Younger ones are kept for it.
  Future<void> settleOrphans({Duration maxAge = Duration.zero}) async {
    final cutoff = _now().subtract(maxAge);
    for (final run in await lostTurns()) {
      if (run.startedAt.isBefore(cutoff) || maxAge == Duration.zero) {
        await finish(run.runId, failed: true);
      }
    }
    // Streaming rows with no stream-turn run behind them cannot be finished.
    final open = await (_db.select(
      _db.messages,
    )..where((m) => m.status.equals(MessageStatus.streaming))).get();
    for (final m in open) {
      final id = m.runId;
      if (id != null && _live.contains(id)) continue;
      if (id != null) {
        final run = await (_db.select(
          _db.runs,
        )..where((r) => r.runId.equals(id))).getSingleOrNull();
        if (run != null) continue; // a stream turn (above) or a run: reattach
      }
      await (_db.update(_db.messages)..where((x) => x.id.equals(m.id))).write(
        const MessagesCompanion(status: Value(MessageStatus.failed)),
      );
    }
  }
}

/// A lost turn's text and activity from its transcript rows ([turnIn]).
RecoveredTurn recoveredTurn(String reply, List<TranscriptRow> span) =>
    RecoveredTurn(reply: reply, steps: activitySteps(span));

/// The activity (thinking and tools, with their arguments, output and how
/// long each took) of a turn's transcript rows, as [ChatRepository] stores
/// steps.
List<({String kind, String label})> activitySteps(List<TranscriptRow> span) {
  final steps = <({String kind, String label})>[];
  // When each call was asked for, by call ID (or by name, without one).
  final askedAt = <String, DateTime>{};
  final calls = <String, TranscriptToolCall>{};
  for (final r in span) {
    if (r.role == 'assistant') {
      if (r.reasoning != null) {
        steps.add((kind: ChatStepKind.reasoningInPlace, label: r.reasoning!));
      }
      for (final c in r.toolCalls) {
        askedAt[c.id ?? c.name] = r.at;
        if (c.id != null) calls[c.id!] = c;
        steps.add((
          kind: ChatStepKind.toolStarted,
          label: toolStepLabel(c.name, preview: c.preview, args: c.arguments),
        ));
      }
    } else if (r.role == 'tool') {
      final call = r.toolCallId == null ? null : calls[r.toolCallId];
      final name = r.toolName ?? call?.name;
      if (name == null) continue;
      final asked = askedAt.remove(r.toolCallId ?? name);
      steps.add((
        kind: ChatStepKind.toolCompleted,
        label: toolStepLabel(
          name,
          output: r.content,
          duration: asked == null ? null : r.at.difference(asked),
        ),
      ));
    }
  }
  return steps;
}
