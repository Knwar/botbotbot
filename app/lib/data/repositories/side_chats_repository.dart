import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';

/// A search hit: a side chat whose title matched, or one of its messages.
class ChatSearchHit {
  const ChatSearchHit({
    required this.sessionId,
    required this.botId,
    required this.title,
    required this.archived,
    this.messageId,
    this.text,
    this.at,
  });

  final String sessionId;
  final String botId;
  final String? title;
  final bool archived;

  /// The matching message; null when the title matched.
  final String? messageId;

  /// The matching message's text.
  final String? text;
  final DateTime? at;
}

/// A bot's side chats as this phone knows them (the `sessions` rows that are
/// not a Bot Chat): what Hermes listed, and what was renamed, pinned or
/// archived here. Search reads them and their synced messages.
class SideChatsRepository {
  SideChatsRepository(this._db);

  final AppDatabase _db;

  /// Stores what Hermes listed for [botId] ([archived]: the Archived view's
  /// list). A session already known as a Bot Chat stays one.
  Future<void> applyList(
    String botId,
    List<SessionDto> list, {
    bool archived = false,
  }) => _db.transaction(() async {
    for (final s in list) {
      await _upsert(botId, s, archived: archived || s.archived);
    }
  });

  /// Stores a change Hermes accepted: only the fields given.
  Future<void> change(
    String botId,
    String sessionId, {
    String? title,
    bool? pinned,
    bool? archived,
  }) => _db
      .into(_db.sessions)
      .insert(
        SessionsCompanion.insert(
          id: sessionId,
          botId: botId,
          title: Value(title),
          pinned: Value(pinned ?? false),
          archived: Value(archived ?? false),
        ),
        onConflict: DoUpdate(
          (_) => SessionsCompanion(
            title: title == null ? const Value.absent() : Value(title),
            pinned: pinned == null ? const Value.absent() : Value(pinned),
            archived: archived == null ? const Value.absent() : Value(archived),
          ),
        ),
      );

  Future<void> _upsert(String botId, SessionDto s, {required bool archived}) =>
      _db
          .into(_db.sessions)
          .insert(
            SessionsCompanion.insert(
              id: s.id,
              botId: botId,
              title: Value(s.title),
              pinned: Value(s.pinned),
              archived: Value(archived),
              lastActive: Value(s.lastActive),
            ),
            onConflict: DoUpdate(
              (_) => SessionsCompanion(
                title: Value(s.title),
                pinned: Value(s.pinned),
                archived: Value(archived),
                lastActive: s.lastActive == null
                    ? const Value.absent()
                    : Value(s.lastActive),
              ),
            ),
          );

  /// The side chats of [botId] archived here or seen in an Archived list:
  /// what the Archived view shows when Hermes cannot be asked.
  Future<List<Session>> archived(String botId) =>
      (_db.select(_db.sessions)
            ..where(
              (s) =>
                  s.botId.equals(botId) &
                  s.isMain.equals(false) &
                  s.archived.equals(true),
            )
            ..orderBy([(s) => OrderingTerm.desc(s.lastActive)]))
          .get();

  /// Forgets a deleted session: its row, messages, turns and queued
  /// messages.
  Future<void> forget(String sessionId) => _db.transaction(() async {
    final runIds = (await (_db.select(
      _db.runs,
    )..where((r) => r.sessionId.equals(sessionId))).get()).map((r) => r.runId);
    await (_db.delete(_db.runSteps)..where((s) => s.runId.isIn(runIds))).go();
    await (_db.delete(
      _db.runs,
    )..where((r) => r.sessionId.equals(sessionId))).go();
    await (_db.delete(
      _db.messages,
    )..where((m) => m.sessionId.equals(sessionId))).go();
    await (_db.delete(
      _db.queuedMessages,
    )..where((q) => q.sessionId.equals(sessionId))).go();
    await (_db.delete(_db.sessions)..where((s) => s.id.equals(sessionId))).go();
  });

  /// Side chats of [botId] whose title or synced messages contain [query]
  /// (case-insensitive for ASCII), titles first, then the newest messages.
  /// Only what this phone has synced is searched. [exclude] are sessions
  /// that are not side chats (a task's follow-up chat).
  Future<List<ChatSearchHit>> search(
    String botId,
    String query, {
    Set<String> exclude = const {},
    int limit = 50,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final pattern = '%${_escape(q)}%';
    bool like(String? text) =>
        text != null && text.toLowerCase().contains(q.toLowerCase());

    final chats = await (_db.select(
      _db.sessions,
    )..where((s) => s.botId.equals(botId) & s.isMain.equals(false))).get();
    final byId = {
      for (final s in chats)
        if (!exclude.contains(s.id)) s.id: s,
    };
    final hits = <ChatSearchHit>[
      for (final s in byId.values)
        if (like(s.title))
          ChatSearchHit(
            sessionId: s.id,
            botId: botId,
            title: s.title,
            archived: s.archived,
          ),
    ];
    if (byId.isEmpty) return hits;
    final rows = await _db
        .customSelect(
          'SELECT id, session_id, content, created_at FROM messages '
          "WHERE session_id IN (${List.filled(byId.length, '?').join(',')}) "
          "AND role IN ('user', 'assistant') "
          "AND content LIKE ? ESCAPE '\\' "
          'ORDER BY created_at DESC LIMIT ?',
          variables: [
            for (final id in byId.keys) Variable<String>(id),
            Variable<String>(pattern),
            Variable<int>(limit),
          ],
          readsFrom: {_db.messages},
        )
        .get();
    for (final r in rows) {
      final s = byId[r.read<String>('session_id')]!;
      hits.add(
        ChatSearchHit(
          sessionId: s.id,
          botId: botId,
          title: s.title,
          archived: s.archived,
          messageId: r.read<String>('id'),
          text: r.read<String>('content'),
          at: r.readNullable<DateTime>('created_at'),
        ),
      );
    }
    return hits;
  }

  static String _escape(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
}
