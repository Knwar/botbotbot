import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../remote/companion_gateway.dart';
import '../sync/outbox.dart';

/// Message statuses (§8).
abstract final class MessageStatus {
  static const sending = 'sending';
  static const sent = 'sent';
  static const failed = 'failed';
  static const streaming = 'streaming';
  static const done = 'done';
}

class MessagesRepository {
  MessagesRepository(
    this._db,
    this._outbox, {
    DateTime Function()? clock,
    Uuid? uuid,
  }) : _now = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final OutboxStore _outbox;
  final DateTime Function() _now;
  final Uuid _uuid;

  Stream<List<Message>> watchSession(String sessionId) =>
      (_db.select(_db.messages)
            ..where((m) => m.sessionId.equals(sessionId))
            ..orderBy([(m) => OrderingTerm.asc(m.createdAt)]))
          .watch();

  /// Sends a main-thread message: shows it at once as `sending` and queues it.
  ///
  /// The transport follows the server's `chatTransport` (§5, §8): under
  /// `runs` the message goes as `POST v1/runs` (outbox `run_create`,
  /// `isChatTurn`), otherwise as a chat-stream turn (outbox `message`).
  /// Returns the message's local ID.
  Future<String> send({
    required String serverId,
    required String botId,
    required String sessionId,
    required String content,
  }) {
    return _db.transaction(() async {
      final localId = _uuid.v4();
      await _db
          .into(_db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'local:$localId',
              sessionId: sessionId,
              role: 'user',
              content: content,
              status: MessageStatus.sending,
              createdAt: _now(),
              localId: Value(localId),
            ),
          );
      await _enqueue(serverId, botId, sessionId, content, localId: localId);
      return localId;
    });
  }

  /// The first run in a thread: the bot's local greeting (once) and, with
  /// it, a turn asking Hermes to introduce itself, which is not shown as a
  /// message of the user's. Returns whether the thread was greeted now.
  Future<bool> greet({
    required String serverId,
    required String botId,
    required String sessionId,
    required String greeting,
    required String introPrompt,
  }) {
    return _db.transaction(() async {
      final any =
          await (_db.select(_db.messages)
                ..where((m) => m.sessionId.equals(sessionId))
                ..limit(1))
              .get();
      // A thread that has messages was greeted, or has history already.
      if (any.isNotEmpty) return false;
      await _db
          .into(_db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'greeting:$sessionId',
              sessionId: sessionId,
              role: 'assistant',
              content: greeting,
              status: MessageStatus.done,
              createdAt: _now(),
            ),
          );
      await _enqueue(serverId, botId, sessionId, introPrompt, localId: null);
      return true;
    });
  }

  Future<void> _enqueue(
    String serverId,
    String botId,
    String sessionId,
    String content, {
    required String? localId,
  }) async {
    final server = await (_db.select(
      _db.servers,
    )..where((s) => s.id.equals(serverId))).getSingleOrNull();
    final asRun = server?.chatTransport == ChatTransport.runs;
    await _outbox.enqueue(asRun ? OutboxKind.runCreate : OutboxKind.message, {
      'botId': botId,
      'sessionId': sessionId,
      if (asRun) 'input': content else 'content': content,
      if (asRun) 'isChatTurn': true,
      'localId': ?localId,
    });
  }

  /// The local ID of a message a bot sent on its own.
  static String botMessageId(int id) => 'bot:$id';

  /// Stores a message a bot sent on its own (a scheduled job's result) in
  /// [sessionId] as a finished message from the bot. Storing it again does
  /// nothing.
  Future<void> insertBotMessage(String sessionId, BotMessageDto m) => _db
      .into(_db.messages)
      .insert(
        MessagesCompanion.insert(
          id: botMessageId(m.id),
          sessionId: sessionId,
          role: 'assistant',
          content: m.text,
          status: MessageStatus.done,
          createdAt: m.createdAt.toLocal(),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// Sends a failed message again, at the end of the queue.
  Future<void> retry(String localId) {
    return _db.transaction(() async {
      final failed = await (_db.select(
        _db.outbox,
      )..where((o) => o.state.equals(OutboxState.failed))).get();
      for (final e in failed) {
        if (decodePayload(e)['localId'] == localId) {
          await _outbox.requeue(e.id);
          await setStatus(localId, MessageStatus.sending);
        }
      }
    });
  }

  Future<void> setStatus(String localId, String status, {String? runId}) =>
      (_db.update(_db.messages)..where((m) => m.localId.equals(localId))).write(
        MessagesCompanion(
          status: Value(status),
          runId: runId == null ? const Value.absent() : Value(runId),
        ),
      );
}
