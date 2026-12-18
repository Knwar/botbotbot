import 'dart:math';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';
import '../sync/outbox.dart';
import 'chat_repository.dart';

/// Run statuses (§3). The app uses the companion's values.
abstract final class RunStatus {
  static const running = 'running';
  static const waiting = 'waiting';
  static const completed = 'completed';
  static const failed = 'failed';
  static const stopped = 'stopped';
  static const lost = 'lost';

  static const terminal = [completed, failed, stopped, lost];
  static bool isTerminal(String s) => terminal.contains(s);
}

/// The placeholder ID of a run not yet accepted by the server.
String localRunId(String idempotencyKey) => 'local:$idempotencyKey';
bool isLocalRunId(String runId) => runId.startsWith('local:');

class RunsRepository {
  RunsRepository(this._db, this._outbox, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase _db;
  final OutboxStore _outbox;
  final DateTime Function() _now;
  late final ChatRepository _chat = ChatRepository(_db, clock: _now);

  Stream<List<Run>> watchRuns(String botId) =>
      (_db.select(_db.runs)
            ..where((r) => r.botId.equals(botId) & r.isChatTurn.equals(false))
            ..orderBy([(r) => OrderingTerm.desc(r.startedAt)]))
          .watch();

  Stream<Run?> watchRun(String runId) => (_db.select(
    _db.runs,
  )..where((r) => r.runId.equals(runId))).watchSingleOrNull();

  Future<Run?> run(String runId) => (_db.select(
    _db.runs,
  )..where((r) => r.runId.equals(runId))).getSingleOrNull();

  Stream<List<RunStep>> watchSteps(String runId) =>
      (_db.select(_db.runSteps)
            ..where((s) => s.runId.equals(runId))
            ..orderBy([(s) => OrderingTerm.asc(s.seq)]))
          .watch();

  /// Runs the server has accepted that are not terminal (reconcile step 3).
  Future<List<Run>> activeRuns() async {
    final rows = await (_db.select(
      _db.runs,
    )..where((r) => r.status.isNotIn(RunStatus.terminal))).get();
    return rows
        .where(
          (r) =>
              !isLocalRunId(r.runId) &&
              // A turn read from the chat stream has no run stream to join.
              r.title != ChatRepository.streamTurn,
        )
        .toList();
  }

  /// "Run as task": shows a placeholder run at once and queues
  /// `POST v1/runs`. Returns the placeholder's run ID.
  Future<String> startTask({
    required String botId,
    required String? sessionId,
    required String input,
    String? title,
  }) {
    return _db.transaction(() async {
      final entry = await _outbox.enqueue(OutboxKind.runCreate, {
        'botId': botId,
        'sessionId': sessionId,
        'input': input,
        'isChatTurn': false,
      });
      final id = localRunId(entry.idempotencyKey);
      await _db
          .into(_db.runs)
          .insert(
            RunsCompanion.insert(
              runId: id,
              botId: botId,
              sessionId: Value(sessionId),
              status: RunStatus.running,
              title: Value(title ?? input),
              startedAt: _now(),
            ),
          );
      return id;
    });
  }

  /// Queues Stop for [runId]. Stop is idempotent on the server.
  Future<void> stop(String runId) async {
    final r = await run(runId);
    if (r == null || RunStatus.isTerminal(r.status)) return;
    await _outbox.enqueue(OutboxKind.stop, {'botId': r.botId, 'runId': runId});
  }

  /// IDs of runs with a Stop still queued (the RunCard's "stopping").
  Stream<Set<String>> watchStopping() => _outbox
      .watchQueuedKind(OutboxKind.stop)
      .map((es) => {for (final e in es) decodePayload(e)['runId']! as String});

  /// Replaces a placeholder with the run the server created.
  Future<void> confirmCreated(String placeholderId, RunDto dto) =>
      (_db.update(_db.runs)..where((r) => r.runId.equals(placeholderId))).write(
        RunsCompanion(runId: Value(dto.runId), status: Value(dto.status)),
      );

  /// Inserts a run the server created for a chat turn.
  Future<void> insertRemote(
    RunDto dto, {
    required String botId,
    String? sessionId,
    bool isChatTurn = false,
  }) async {
    await _db
        .into(_db.runs)
        .insertOnConflictUpdate(
          RunsCompanion.insert(
            runId: dto.runId,
            botId: botId,
            sessionId: Value(sessionId),
            status: dto.status,
            title: Value(isChatTurn ? null : dto.title),
            isChatTurn: Value(isChatTurn),
            startedAt: dto.startedAt ?? _now(),
            endedAt: Value(dto.endedAt),
          ),
        );
    // A chat turn's reply is a bubble, filled from the run's events.
    if (isChatTurn) await _chat.ensureReply(dto.runId, sessionId);
  }

  /// Overwrites status and fields from `GET v1/runs/{id}` (reconcile step 3).
  Future<void> applyRemote(RunDto dto) =>
      (_db.update(_db.runs)..where((r) => r.runId.equals(dto.runId))).write(
        RunsCompanion(
          status: Value(dto.status),
          title: dto.title == null ? const Value.absent() : Value(dto.title),
          endedAt: dto.endedAt == null
              ? const Value.absent()
              : Value(dto.endedAt),
        ),
      );

  Future<void> setStatus(String runId, String status) =>
      (_db.update(_db.runs)..where((r) => r.runId.equals(runId))).write(
        RunsCompanion(
          status: Value(status),
          endedAt: RunStatus.isTerminal(status)
              ? Value(_now())
              : const Value.absent(),
        ),
      );

  /// Applies one event of the run stream (reconcile step 4, and live).
  ///
  /// - A snapshot (§5 "App merge rule") overwrites the run's status and
  ///   fields from `run`, keeps the stored steps, sets [Run.stepsTruncated]
  ///   and moves `lastEventId` to the snapshot's seq.
  /// - Any other event is stored as a step under its seq; a seq already
  ///   stored is ignored, so replays never duplicate steps.
  Future<void> applyStreamEvent(String runId, RunStreamEvent event) {
    return _db.transaction(() async {
      switch (event) {
        case RunSnapshot(:final run):
          // Never moves lastEventId back: after a relaunch the stored one
          // may be ahead of a stale snapshot, and a lower one would replay
          // (and so be told to snapshot) again.
          final stored = (await this.run(runId))?.lastEventId;
          await (_db.update(
            _db.runs,
          )..where((r) => r.runId.equals(runId))).write(
            RunsCompanion(
              status: Value(run.status),
              title: run.title == null
                  ? const Value.absent()
                  : Value(run.title),
              endedAt: run.endedAt == null
                  ? const Value.absent()
                  : Value(run.endedAt),
              stepsTruncated: Value(event.stepsTruncated),
              lastEventId: Value(max(stored ?? 0, event.id)),
            ),
          );
        case RunEventMessage(event: final name, :final data):
          final current = await run(runId);
          final chatTurn = current?.isChatTurn ?? false;
          final delta = chatTurn && name.endsWith('.delta')
              ? deltaTextOf(data)
              : null;
          final step = delta != null
              ? (kind: ChatStepKind.delta, label: delta)
              : chatTurn
              ? chatRunStepFor(name, data)
              : runStepFor(name, data);
          if (step != null) {
            await _db
                .into(_db.runSteps)
                .insert(
                  RunStepsCompanion.insert(
                    runId: runId,
                    seq: event.id,
                    kind: step.kind,
                    label: step.label,
                    at: _now(),
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
          if (delta != null) await _chat.syncRunText(runId);
          final status = runStatusFor(name);
          if (chatTurn && status != null && RunStatus.isTerminal(status)) {
            final out = data['output'];
            await _chat.syncRunText(
              runId,
              fallback: out is String ? out : null,
            );
            await _chat.finish(
              runId,
              failed:
                  status != RunStatus.completed && status != RunStatus.stopped,
              stopped: status == RunStatus.stopped,
            );
          }
          final last = (await run(runId))?.lastEventId;
          await (_db.update(
            _db.runs,
          )..where((r) => r.runId.equals(runId))).write(
            RunsCompanion(
              // Only moves forward: a replayed event never rewinds it.
              lastEventId: Value(max(last ?? 0, event.id)),
              status: status == null ? const Value.absent() : Value(status),
              endedAt: status != null && RunStatus.isTerminal(status)
                  ? Value(_now())
                  : const Value.absent(),
            ),
          );
      }
    });
  }
}

/// A step to show on the RunCard, or null for events that are not steps
/// (token deltas, heartbeats).
///
/// Provisional: Hermes's run event names are recorded by phase 0 (S1) into
/// the fixtures; this mapping follows them when they land.
({String kind, String label})? runStepFor(
  String event,
  Map<String, Object?> data,
) {
  if (event.endsWith('.delta') || event == 'ping') return null;
  final label =
      data['label'] ?? data['tool'] ?? data['name'] ?? data['summary'] ?? event;
  return (kind: event, label: label.toString());
}

/// A step of a chat turn sent as a run: its tools in the labels the chat
/// thread reads ([toolStepLabel]), with what Hermes's run stream says of
/// them (`tool.started`: the tool and its preview; `tool.completed`: how
/// long it took, the start of its output, whether it failed).
({String kind, String label})? chatRunStepFor(
  String event,
  Map<String, Object?> data,
) {
  String? text(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
  final tool = text(data['tool']) ?? text(data['tool_name']);
  if (tool != null && event == 'tool.started') {
    return (
      kind: ChatStepKind.toolStarted,
      label: toolStepLabel(
        tool,
        preview: (text(data['preview']) ?? text(data['label']))?.trim(),
      ),
    );
  }
  if (tool != null && event == 'tool.completed') {
    final secs = data['duration'];
    return (
      kind: data['error'] == true
          ? ChatStepKind.toolFailed
          : ChatStepKind.toolCompleted,
      label: toolStepLabel(
        tool,
        output: text(data['preview']),
        duration: secs is num
            ? Duration(milliseconds: (secs * 1000).round())
            : null,
      ),
    );
  }
  if (event == 'reasoning.available' && text(data['text']) != null) {
    return (kind: ChatStepKind.thinking, label: text(data['text'])!.trim());
  }
  return runStepFor(event, data);
}

/// The run status an event implies, if any.
String? runStatusFor(String event) => switch (event) {
  'run.completed' => RunStatus.completed,
  'run.failed' => RunStatus.failed,
  'run.stopped' || 'run.cancelled' => RunStatus.stopped,
  'approval.request' || 'clarify.request' => RunStatus.waiting,
  'approval.responded' || 'clarify.responded' => RunStatus.running,
  _ => null,
};
