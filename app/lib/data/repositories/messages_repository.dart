import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../attachments/attachment.dart';
import '../attachments/attachment_files.dart';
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

  /// A reply the user stopped: what streamed until then stays.
  static const stopped = 'stopped';

  /// A message still on its way: the bot is busy in its session.
  static const pending = [sending, streaming];
}

class MessagesRepository {
  MessagesRepository(
    this._db,
    this._outbox, {
    DateTime Function()? clock,
    Uuid? uuid,
    this.files,
  }) : _now = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final OutboxStore _outbox;

  /// Where images read from Hermes's transcript are kept; without it they
  /// are not brought in (only `https:` ones are named).
  final AttachmentFiles? files;
  final DateTime Function() _now;
  final Uuid _uuid;

  Stream<List<Message>> watchSession(String sessionId) =>
      (_db.select(_db.messages)
            ..where((m) => m.sessionId.equals(sessionId))
            ..orderBy([(m) => OrderingTerm.asc(m.createdAt)]))
          .watch();

  Future<List<Message>> session(String sessionId) => (_db.select(
    _db.messages,
  )..where((m) => m.sessionId.equals(sessionId))).get();

  /// Sends a main-thread message: shows it at once as `sending` and queues it.
  ///
  /// The transport follows the server's `chatTransport` (§5, §8): under
  /// `runs` the message goes as `POST v1/runs` (outbox `run_create`,
  /// `isChatTurn`), otherwise as a chat-stream turn (outbox `message`).
  /// Returns the message's local ID. [attachments] (kept in app storage)
  /// go with it: files are uploaded when the outbox sends it.
  Future<String> send({
    required String serverId,
    required String botId,
    required String sessionId,
    required String content,
    List<ChatAttachment> attachments = const [],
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
              attachments: Value(ChatAttachment.encodeList(attachments)),
            ),
          );
      await _enqueue(
        serverId,
        botId,
        sessionId,
        content,
        localId: localId,
        attachments: attachments,
      );
      return localId;
    });
  }

  /// Records [attachments] (uploaded since) on the message [localId].
  Future<void> setAttachments(
    String localId,
    List<ChatAttachment> attachments,
  ) =>
      (_db.update(_db.messages)..where((m) => m.localId.equals(localId))).write(
        MessagesCompanion(
          attachments: Value(ChatAttachment.encodeList(attachments)),
        ),
      );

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
      await hidePrompt(sessionId, introPrompt);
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
    List<ChatAttachment> attachments = const [],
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
      if (attachments.isNotEmpty)
        'attachments': [for (final a in attachments) a.toJson()],
    });
  }

  /// The settings key of the prompt the app sent in [sessionId] without
  /// showing it (the intro turn of [greet]).
  static String hiddenPromptKey(String sessionId) => 'thread.hidden.$sessionId';

  /// Remembers that [content] was sent in [sessionId] without a row of its
  /// own, so [mergeTranscript] does not bring it in as the user's message.
  Future<void> hidePrompt(String sessionId, String content) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: hiddenPromptKey(sessionId),
          value: content.trim(),
        ),
      );

  /// The ID a message read from Hermes's transcript is stored under: the
  /// same row read twice is stored once.
  static String transcriptMessageId(String sessionId, TranscriptRow row) =>
      'h:$sessionId:${row.at.microsecondsSinceEpoch}:${row.role}';

  /// Brings [sessionId] in step with Hermes's transcript [rows] (oldest
  /// first): every message of the user and every final answer the thread
  /// lacks is added at its server time. Returns how many were added, and
  /// the IDs of the local messages the rows matched.
  ///
  /// A row is already here when a local message has the same role and text
  /// within [window] of it (the nearest one counts, each local message once),
  /// or, for an answer, when a turn's reply ended within [replySkew] of it
  /// (its streamed text may differ from Hermes's final wording). Rows from
  /// the first message still on its way (sending, or a reply streaming)
  /// onwards are left to the send and the stream, so nothing is doubled.
  /// The hidden intro prompt ([hidePrompt]) is never added.
  Future<({int added, Set<String> matched})> mergeTranscript(
    String sessionId,
    List<TranscriptRow> rows, {
    Duration window = const Duration(hours: 24),
    Duration replySkew = const Duration(minutes: 2),
  }) => _db.transaction(() async {
    final local = await (_db.select(
      _db.messages,
    )..where((m) => m.sessionId.equals(sessionId))).get();
    final hidden =
        (await (_db.select(_db.settings)
                  ..where((s) => s.key.equals(hiddenPromptKey(sessionId))))
                .getSingleOrNull())
            ?.value;
    DateTime? cutoff;
    for (final m in local) {
      if (m.status == MessageStatus.sending ||
          m.status == MessageStatus.streaming) {
        final at = m.createdAt.toUtc();
        if (cutoff == null || at.isBefore(cutoff)) cutoff = at;
      }
    }
    final used = <String>{};
    Message? nearest(
      TranscriptRow r,
      bool Function(Message) fits,
      Duration max,
    ) {
      Message? best;
      Duration? bestGap;
      for (final m in local) {
        if (used.contains(m.id) || m.role != r.role || !fits(m)) continue;
        final gap = m.createdAt.toUtc().difference(r.at).abs();
        if (gap > max || (bestGap != null && gap >= bestGap)) continue;
        best = m;
        bestGap = gap;
      }
      return best;
    }

    var added = 0;
    for (final r in rows) {
      final text = r.content.trim();
      final carries =
          r.role == 'user' && (r.images.isNotEmpty || r.files.isNotEmpty);
      final isMessage =
          (text.isNotEmpty || carries) &&
          (r.role == 'user' ||
              (r.role == 'assistant' &&
                  (r.endsTurn ||
                      (r.finishReason == null && r.toolCalls.isEmpty))));
      if (!isMessage) continue;
      if (cutoff != null && !r.at.isBefore(cutoff)) continue;
      if (r.role == 'user' && text == hidden) continue;
      final match =
          nearest(r, (m) => m.content.trim() == text, window) ??
          (r.role == 'assistant'
              ? nearest(r, (m) => m.runId != null, replySkew)
              : null);
      if (match != null) {
        used.add(match.id);
        continue;
      }
      final id = transcriptMessageId(sessionId, r);
      final known = await (_db.select(
        _db.messages,
      )..where((m) => m.id.equals(id))).getSingleOrNull();
      if (known != null) continue;
      await _db
          .into(_db.messages)
          .insert(
            MessagesCompanion.insert(
              id: id,
              sessionId: sessionId,
              role: r.role,
              content: r.content,
              status: r.role == 'user'
                  ? MessageStatus.sent
                  : MessageStatus.done,
              createdAt: r.at.toLocal(),
              attachments: Value(
                ChatAttachment.encodeList(await _transcriptAttachments(r)),
              ),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      added++;
    }
    return (added: added, matched: used);
  });

  /// What a transcript row carries, as attachments: its images (a `data:`
  /// one stored in [files]) and the files its text names.
  Future<List<ChatAttachment>> _transcriptAttachments(TranscriptRow r) async {
    final out = <ChatAttachment>[];
    for (final (i, url) in r.images.indexed) {
      if (url.startsWith('data:')) {
        final saved = await files?.saveDataImage(url, index: i);
        if (saved != null) out.add(saved);
      } else {
        out.add(
          ChatAttachment(
            kind: AttachmentKind.image,
            name: 'image-${i + 1}',
            url: url,
          ),
        );
      }
    }
    for (final path in r.files) {
      final name = nameFromMachinePath(path);
      out.add(
        ChatAttachment(
          kind: AttachmentKind.file,
          name: name,
          mime: mimeOf(name),
          remotePath: path,
        ),
      );
    }
    return out;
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

  /// Whether [sessionId] has a message on its way (sending) or a reply
  /// still streaming: the bot is busy there.
  Future<bool> busy(String sessionId) async =>
      (await (_db.select(_db.messages)
                ..where(
                  (m) =>
                      m.sessionId.equals(sessionId) &
                      m.status.isIn(MessageStatus.pending),
                )
                ..limit(1))
              .get())
          .isNotEmpty;

  /// Shows a redirect ([text] steered into the running turn) as the user's
  /// message, already sent: it is not queued.
  Future<void> addSteer(String sessionId, String text) => _db
      .into(_db.messages)
      .insert(
        MessagesCompanion.insert(
          id: 'steer:${_uuid.v4()}',
          sessionId: sessionId,
          role: 'user',
          content: text,
          status: MessageStatus.sent,
          createdAt: _now(),
        ),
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
