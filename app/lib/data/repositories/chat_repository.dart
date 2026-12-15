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

  /// Label: `{"n": tool name}`.
  static const toolCompleted = 'tool.completed';
  static const toolFailed = 'tool.failed';

  /// Label: the first part of one step's reasoning, as it streamed.
  static const thinking = 'thinking';

  /// Label: one step's full reasoning, stored when the turn completed.
  static const reasoning = 'reasoning';

  /// What a turn's activity (thinking and tools) is made of.
  static const activity = [
    toolStarted,
    toolCompleted,
    toolFailed,
    thinking,
    reasoning,
  ];
}

/// The label of a tool step.
String toolStepLabel(String name, {String? preview}) =>
    jsonEncode({'n': name, 'p': ?preview});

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
  Future<void> record(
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
          ):
            await _step(
              runId,
              ++seq,
              started
                  ? ChatStepKind.toolStarted
                  : ok
                  ? ChatStepKind.toolCompleted
                  : ChatStepKind.toolFailed,
              toolStepLabel(label, preview: started ? preview : null),
            );
          case ChatThinking(:final text):
            await _step(runId, ++seq, ChatStepKind.thinking, text);
          case ChatDone(:final failed, :final reasoning):
            ended = true;
            for (final r in reasoning) {
              await _step(runId, ++seq, ChatStepKind.reasoning, r);
            }
            await finish(runId, failed: failed);
        }
      }
      // The stream closed without saying why: take what arrived as the reply.
      if (!ended) await finish(runId);
    } on Object {
      // Cut mid-reply (offline, app paused). The turn cannot be resumed.
      if (!ended) await finish(runId, failed: true);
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

  /// Ends a turn's reply: `done`, or `failed` when it was cut or errored.
  Future<void> finish(String runId, {bool failed = false}) async {
    await (_db.update(_db.messages)..where(
          (m) =>
              m.id.equals(assistantId(runId)) &
              m.status.equals(MessageStatus.streaming),
        ))
        .write(
          MessagesCompanion(
            status: Value(failed ? MessageStatus.failed : MessageStatus.done),
          ),
        );
    final run = await (_db.select(
      _db.runs,
    )..where((r) => r.runId.equals(runId))).getSingleOrNull();
    if (run != null && !RunStatus.isTerminal(run.status)) {
      await (_db.update(_db.runs)..where((r) => r.runId.equals(runId))).write(
        RunsCompanion(
          status: Value(failed ? RunStatus.failed : RunStatus.completed),
          endedAt: Value(_now()),
        ),
      );
    }
  }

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

  /// Chat-stream replies nobody is reading any more (the app was closed)
  /// cannot continue: mark them failed. Replies of runs the server still
  /// follows are kept.
  Future<void> settleOrphans() async {
    final open = await (_db.select(
      _db.messages,
    )..where((m) => m.status.equals(MessageStatus.streaming))).get();
    for (final m in open) {
      final id = m.runId;
      if (id != null && _live.contains(id)) continue;
      final run = id == null
          ? null
          : await (_db.select(
              _db.runs,
            )..where((r) => r.runId.equals(id))).getSingleOrNull();
      if (run != null && run.title != streamTurn) continue; // a run: reattach
      if (id != null) await finish(id, failed: true);
      await (_db.update(_db.messages)..where((x) => x.id.equals(m.id))).write(
        const MessagesCompanion(status: Value(MessageStatus.failed)),
      );
    }
  }
}
