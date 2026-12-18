import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';

/// Outbox kinds (spec §8).
abstract final class OutboxKind {
  static const message = 'message';
  static const runCreate = 'run_create';
  static const resolve = 'resolve';
  static const stop = 'stop';
}

/// Independent queues within the outbox, drained in declaration order.
///
/// Each lane is strictly ordered and has its own head-of-line blocking; a
/// lane held on busy or backoff does not hold up another lane.
enum OutboxLane {
  /// Approval and clarify answers. Drained first so an answer never waits
  /// behind a run creation or message held on busy (the run being answered
  /// may be the very thing keeping the server busy).
  answers({OutboxKind.resolve}),

  /// Messages, run creations and stops, in the order the user made them.
  conversation({OutboxKind.message, OutboxKind.runCreate, OutboxKind.stop});

  const OutboxLane(this.kinds);

  final Set<String> kinds;
}

/// Outbox states. A sent entry is deleted.
abstract final class OutboxState {
  /// Waiting to be sent (or retried after a transient failure).
  static const pending = 'pending';

  /// The server said busy (429, or 503 with `Retry-After`): "busy, queued".
  static const busy = 'busy';

  /// Given up: a refusal, or too many transient failures. Out of the queue
  /// until [OutboxStore.requeue].
  static const failed = 'failed';
}

/// The retry rules for outbox replay.
///
/// - Entries go into an [OutboxLane]: answers first, then the conversation
///   (messages, runs, stops). Within a lane entries are sent strictly in
///   insertion order: the head blocks the rest of its lane until it is sent
///   or has failed for good, so a later message can never overtake an
///   earlier one. A blocked lane does not block the other lane.
/// - Offline: nothing is sent in any lane and no attempt is counted.
/// - Busy: retried after `Retry-After` exactly; does not count toward
///   [maxAttempts].
/// - Transient (5xx without `Retry-After`, timeouts): exponential backoff from
///   [base], doubled per attempt, capped at [cap], with jitter in [d/2, d].
///   After [maxAttempts] transient failures the entry fails.
/// - Rejected (4xx such as `already_resolved`, `expired`): fails at once and
///   the queue moves on.
/// - Auth lost: every lane stops; entries stay for after re-pairing.
class RetryPolicy {
  const RetryPolicy({
    this.base = const Duration(seconds: 2),
    this.cap = const Duration(minutes: 5),
    this.maxAttempts = 8,
  });

  final Duration base;
  final Duration cap;
  final int maxAttempts;

  /// The wait after the [attempt]th transient failure (1-based).
  Duration backoff(int attempt, Random random) {
    final exp = base.inMilliseconds * pow(2, max(0, attempt - 1));
    final full = min(exp.toDouble(), cap.inMilliseconds.toDouble());
    final jittered = full / 2 + random.nextDouble() * full / 2;
    return Duration(milliseconds: jittered.round());
  }
}

class OutboxStore {
  OutboxStore(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  /// Adds an intent at the end of the queue. The idempotency key is created
  /// here once and reused on every attempt (it becomes the `Idempotency-Key`
  /// header on run creation).
  Future<OutboxEntry> enqueue(
    String kind,
    Map<String, Object?> payload, {
    String? idempotencyKey,
  }) {
    return _db
        .into(_db.outbox)
        .insertReturning(
          OutboxCompanion.insert(
            kind: kind,
            payload: jsonEncode(payload),
            idempotencyKey: idempotencyKey ?? _uuid.v4(),
          ),
        );
  }

  /// The first entry of [lane] still queued (not failed), due or not.
  Future<OutboxEntry?> head(OutboxLane lane) {
    return (_db.select(_db.outbox)
          ..where(
            (o) =>
                o.kind.isIn(lane.kinds) & o.state.isNotIn([OutboxState.failed]),
          )
          ..orderBy([(o) => OrderingTerm.asc(o.id)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Replaces the payload of entry [id] (what was done of it so far).
  Future<void> updatePayload(int id, Map<String, Object?> payload) =>
      (_db.update(_db.outbox)..where((o) => o.id.equals(id))).write(
        OutboxCompanion(payload: Value(jsonEncode(payload))),
      );

  Future<void> remove(int id) =>
      (_db.delete(_db.outbox)..where((o) => o.id.equals(id))).go();

  /// Busy does not count as an attempt: [OutboxEntry.attempts] counts only
  /// transient failures (and the final failure), so it never ends a wait on
  /// a busy server and backoff after busy replies still starts from base.
  Future<void> markBusy(OutboxEntry e, DateTime nextAttemptAt) =>
      _update(e.id, OutboxState.busy, e.attempts, nextAttemptAt);

  Future<void> markRetry(OutboxEntry e, DateTime nextAttemptAt) =>
      _update(e.id, OutboxState.pending, e.attempts + 1, nextAttemptAt);

  Future<void> markFailed(OutboxEntry e) =>
      _update(e.id, OutboxState.failed, e.attempts + 1, null);

  /// Puts a failed entry back at the end of the queue, with the same
  /// idempotency key, so a manual retry cannot overtake newer intents.
  Future<void> requeue(int id) async {
    await _db.transaction(() async {
      final e = await (_db.select(
        _db.outbox,
      )..where((o) => o.id.equals(id))).getSingleOrNull();
      if (e == null || e.state != OutboxState.failed) return;
      await remove(id);
      await _db
          .into(_db.outbox)
          .insert(
            OutboxCompanion.insert(
              kind: e.kind,
              payload: e.payload,
              idempotencyKey: e.idempotencyKey,
            ),
          );
    });
  }

  Future<void> _update(int id, String state, int attempts, DateTime? next) =>
      (_db.update(_db.outbox)..where((o) => o.id.equals(id))).write(
        OutboxCompanion(
          state: Value(state),
          attempts: Value(attempts),
          nextAttemptAt: Value(next),
        ),
      );

  Stream<List<OutboxEntry>> watchAll() => (_db.select(
    _db.outbox,
  )..orderBy([(o) => OrderingTerm.asc(o.id)])).watch();

  /// Entries of [kind] still queued (pending or busy).
  Future<List<OutboxEntry>> queuedKind(String kind) => _queuedKind(kind).get();

  Stream<List<OutboxEntry>> watchQueuedKind(String kind) =>
      _queuedKind(kind).watch();

  SimpleSelectStatement<$OutboxTable, OutboxEntry> _queuedKind(String kind) =>
      _db.select(_db.outbox)
        ..where(
          (o) => o.kind.equals(kind) & o.state.isNotIn([OutboxState.failed]),
        )
        ..orderBy([(o) => OrderingTerm.asc(o.id)]);
}

Map<String, Object?> decodePayload(OutboxEntry e) =>
    (jsonDecode(e.payload) as Map).cast<String, Object?>();
