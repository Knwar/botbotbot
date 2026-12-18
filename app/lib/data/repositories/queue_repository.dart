import 'package:drift/drift.dart';

import '../attachments/attachment.dart';
import '../db/app_database.dart';

/// Messages written while the bot was busy, per session, in order. The sync
/// engine sends the first one when the session's reply ends
/// (`SyncEngine.flushQueue`), unless the queue is paused: after a Stop it
/// waits until the user resumes it.
class QueueRepository {
  QueueRepository(this._db, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  Future<int> add({
    required String serverId,
    required String botId,
    required String sessionId,
    required String content,
    List<ChatAttachment> attachments = const [],
  }) => _db
      .into(_db.queuedMessages)
      .insert(
        QueuedMessagesCompanion.insert(
          serverId: serverId,
          botId: botId,
          sessionId: sessionId,
          content: content,
          createdAt: _now(),
          attachments: Value(ChatAttachment.encodeList(attachments)),
        ),
      );

  Stream<List<QueuedMessage>> watch(String sessionId) =>
      (_db.select(_db.queuedMessages)
            ..where((q) => q.sessionId.equals(sessionId))
            ..orderBy([(q) => OrderingTerm.asc(q.id)]))
          .watch();

  /// The next message of [sessionId] to send, if any.
  Future<QueuedMessage?> next(String sessionId) =>
      (_db.select(_db.queuedMessages)
            ..where((q) => q.sessionId.equals(sessionId))
            ..orderBy([(q) => OrderingTerm.asc(q.id)])
            ..limit(1))
          .getSingleOrNull();

  Future<QueuedMessage?> byId(int id) => (_db.select(
    _db.queuedMessages,
  )..where((q) => q.id.equals(id))).getSingleOrNull();

  /// The sessions with something queued.
  Future<Set<String>> sessions() async => {
    for (final q in await _db.select(_db.queuedMessages).get()) q.sessionId,
  };

  Future<void> edit(int id, String content) =>
      (_db.update(_db.queuedMessages)..where((q) => q.id.equals(id))).write(
        QueuedMessagesCompanion(content: Value(content)),
      );

  /// Removes [id]; true when it was still queued.
  Future<bool> remove(int id) async =>
      await (_db.delete(
        _db.queuedMessages,
      )..where((q) => q.id.equals(id))).go() >
      0;

  static String _pausedKey(String sessionId) => 'queue.paused.$sessionId';

  /// Paused after a Stop: nothing is sent until [setPaused] false.
  Future<void> setPaused(String sessionId, bool paused) => paused
      ? _db
            .into(_db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(key: _pausedKey(sessionId), value: '1'),
            )
      : (_db.delete(
          _db.settings,
        )..where((s) => s.key.equals(_pausedKey(sessionId)))).go();

  Future<bool> paused(String sessionId) async =>
      await (_db.select(
        _db.settings,
      )..where((s) => s.key.equals(_pausedKey(sessionId)))).getSingleOrNull() !=
      null;

  Stream<bool> watchPaused(String sessionId) =>
      (_db.select(_db.settings)
            ..where((s) => s.key.equals(_pausedKey(sessionId))))
          .watchSingleOrNull()
          .map((s) => s != null);
}
