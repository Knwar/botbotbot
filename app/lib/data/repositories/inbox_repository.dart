import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';
import '../sync/outbox.dart';

/// Inbox statuses (§3).
abstract final class InboxStatus {
  static const pending = 'pending';
  static const unanswerable = 'unanswerable';
  static const resolved = 'resolved';
  static const dismissed = 'dismissed';
  static const expired = 'expired';
  static const superseded = 'superseded';

  static const open = [pending, unanswerable];
}

class InboxRepository {
  InboxRepository(this._db, this._outbox, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase _db;
  final OutboxStore _outbox;
  final DateTime Function() _now;

  /// Pending and unanswerable items, newest expiry last.
  Stream<List<InboxItem>> watchOpen({String? botId}) {
    final q = _db.select(_db.inboxItems)
      ..where((i) => i.status.isIn(InboxStatus.open))
      ..orderBy([(i) => OrderingTerm.asc(i.expiresAt)]);
    if (botId != null) q.where((i) => i.botId.equals(botId));
    return q.watch();
  }

  /// Approvals and clarify requests of [botId] in any status, for the chat
  /// thread (answered ones stay on the thread as a line).
  Stream<List<InboxItem>> watchRequests(String botId) =>
      (_db.select(_db.inboxItems)
            ..where(
              (i) =>
                  i.botId.equals(botId) & i.kind.isIn(['approval', 'clarify']),
            )
            ..orderBy([(i) => OrderingTerm.asc(i.expiresAt)]))
          .watch();

  Stream<InboxItem?> watchItem(String id) => (_db.select(
    _db.inboxItems,
  )..where((i) => i.id.equals(id))).watchSingleOrNull();

  Future<InboxItem?> item(String id) => (_db.select(
    _db.inboxItems,
  )..where((i) => i.id.equals(id))).getSingleOrNull();

  /// Answers an item: marks it resolved at once (optimistic) and queues
  /// `POST /inbox/{id}/resolve`. [body] is `{choice}`, `{answer}`,
  /// `{choiceId}` or `{dismiss: true}` (§4).
  Future<void> resolve(String itemId, Map<String, Object?> body) {
    return _db.transaction(() async {
      final current = await item(itemId);
      if (current == null) throw StateError('No inbox item $itemId');
      await _setStatus(
        itemId,
        body['dismiss'] == true ? InboxStatus.dismissed : InboxStatus.resolved,
        resolution: jsonEncode(body),
      );
      await _outbox.enqueue(OutboxKind.resolve, {
        'itemId': itemId,
        'body': body,
        'previousStatus': current.status,
      });
    });
  }

  /// Applies the server's answer to a resolve.
  Future<void> applyRemote(InboxItemDto dto) => _upsert(dto);

  /// Sets an item's status after the server refused a resolve
  /// (`already_resolved`, `expired`, `unanswerable`) or it failed for good.
  Future<void> setStatus(String itemId, String status) =>
      _setStatus(itemId, status);

  /// Merges `GET /inbox?status=pending` (reconcile step 2, background sync).
  ///
  /// - Remote items are upserted; `notifiedLocally` is kept.
  /// - An item with a resolve still queued in the outbox keeps its local,
  ///   optimistic state.
  /// - A local open item the server no longer lists was answered elsewhere
  ///   or expired: it becomes `expired` if past `expiresAt`, else `resolved`.
  Future<void> mergePending(List<InboxItemDto> remote) {
    return _db.transaction(() async {
      final queued = {
        for (final e in await _outbox.queuedKind(OutboxKind.resolve))
          decodePayload(e)['itemId'],
      };
      for (final dto in remote) {
        if (queued.contains(dto.id)) continue;
        await _upsert(dto);
      }
      final remoteIds = remote.map((d) => d.id).toSet();
      final stale =
          await (_db.select(_db.inboxItems)..where(
                (i) =>
                    i.status.isIn(InboxStatus.open) & i.id.isNotIn(remoteIds),
              ))
              .get();
      final now = _now();
      for (final i in stale) {
        final expired = i.expiresAt != null && !i.expiresAt!.isAfter(now);
        await _setStatus(
          i.id,
          expired ? InboxStatus.expired : InboxStatus.resolved,
        );
      }
    });
  }

  /// The user's message that started the turn [item] was raised in, or null
  /// when it is not stored (a task run, or the message was pruned).
  Future<String?> originalRequest(InboxItem item) async {
    final runId = item.runId;
    if (runId == null) return null;
    final m =
        await (_db.select(_db.messages)
              ..where((m) => m.runId.equals(runId) & m.role.equals('user'))
              ..limit(1))
            .getSingleOrNull();
    final text = m?.content.trim();
    return text == null || text.isEmpty ? null : text;
  }

  /// The push handler calls this when a push for [itemId] was acked, so
  /// background sync does not notify it again.
  Future<void> markNotified(String itemId) =>
      (_db.update(_db.inboxItems)..where((i) => i.id.equals(itemId))).write(
        const InboxItemsCompanion(notifiedLocally: Value(true)),
      );

  Future<void> _upsert(InboxItemDto d) async {
    await _db
        .into(_db.inboxItems)
        .insert(
          InboxItemsCompanion.insert(
            id: d.id,
            botId: d.botId,
            runId: Value(d.runId),
            sessionId: Value(d.sessionId),
            promptId: Value(d.promptId),
            kind: d.kind,
            summary: d.summary,
            payload: jsonEncode(d.payload),
            risk: d.risk,
            status: d.status,
            answerable: d.answerable,
            expiresAt: Value(d.expiresAt),
            resolution: Value(
              d.resolution == null ? null : jsonEncode(d.resolution),
            ),
          ),
          // Everything but notifiedLocally comes from the server.
          onConflict: DoUpdate(
            (_) => InboxItemsCompanion(
              botId: Value(d.botId),
              runId: Value(d.runId),
              sessionId: Value(d.sessionId),
              promptId: Value(d.promptId),
              kind: Value(d.kind),
              summary: Value(d.summary),
              payload: Value(jsonEncode(d.payload)),
              risk: Value(d.risk),
              status: Value(d.status),
              answerable: Value(d.answerable),
              expiresAt: Value(d.expiresAt),
              resolution: Value(
                d.resolution == null ? null : jsonEncode(d.resolution),
              ),
            ),
          ),
        );
  }

  Future<void> _setStatus(String id, String status, {String? resolution}) =>
      (_db.update(_db.inboxItems)..where((i) => i.id.equals(id))).write(
        InboxItemsCompanion(
          status: Value(status),
          resolution: resolution == null
              ? const Value.absent()
              : Value(resolution),
        ),
      );
}
