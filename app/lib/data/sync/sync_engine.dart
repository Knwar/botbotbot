import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../attachments/attachment.dart';
import '../attachments/attachment_files.dart';
import '../db/app_database.dart';
import '../remote/companion_gateway.dart';
import '../repositories/chat_repository.dart';
import '../repositories/inbox_repository.dart';
import '../repositories/messages_repository.dart';
import '../repositories/queue_repository.dart';
import '../repositories/runs_repository.dart';
import '../repositories/servers_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/side_chats_repository.dart';
import 'outbox.dart';

/// Drains the outbox in order and keeps Drift in step with the companion
/// (spec §8 "Data flow").
///
/// The app calls [connect] when it is online and in the foreground, and
/// [disconnect] when it goes to `paused` or offline: no sockets stay open in
/// the background.
class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required this._gateway,
    required this._serverId,
    this._policy = const RetryPolicy(),
    DateTime Function()? clock,
    Random? random,
    this._onAuthLost,
    Future<void>? ready,
    AttachmentFiles? files,
  }) : ready = ready ?? Future.value(),
       _now = clock ?? DateTime.now,
       _random = random ?? Random(),
       outbox = OutboxStore(db),
       settings = SettingsRepository(db),
       servers = ServersRepository(db),
       files = files ?? AttachmentFiles.appSupport() {
    inbox = InboxRepository(db, outbox, clock: _now);
    runs = RunsRepository(db, outbox, clock: _now);
    messages = MessagesRepository(db, outbox, clock: _now, files: this.files);
    chat = ChatRepository(db, clock: _now);
    queue = QueueRepository(db, clock: _now);
    sideChats = SideChatsRepository(db);
  }

  final CompanionGateway _gateway;
  final String _serverId;
  final RetryPolicy _policy;
  final DateTime Function() _now;
  final Random _random;
  final void Function()? _onAuthLost;

  /// Completes once the database holds this machine's data (see
  /// `MachineDataGate`); read nothing of it before.
  final Future<void> ready;

  final OutboxStore outbox;

  /// Attachments kept on the phone (sent from it, or read from transcripts).
  final AttachmentFiles files;
  final SettingsRepository settings;
  final ServersRepository servers;
  late final InboxRepository inbox;
  late final RunsRepository runs;
  late final MessagesRepository messages;
  late final ChatRepository chat;
  late final QueueRepository queue;
  late final SideChatsRepository sideChats;

  final _appearance = StreamController<String>.broadcast();

  /// Bots whose picture or backgrounds another phone changed
  /// (`appearance.changed`): the bot list must be fetched again.
  Stream<String> get appearanceChanges => _appearance.stream;

  final _pairing = StreamController<String>.broadcast();

  /// Bots someone asked to message on a platform, or whose requests were
  /// answered (`pairing.changed`): Needs you must be fetched again.
  Stream<String> get pairingChanges => _pairing.stream;

  /// Whether the outbox may be drained. [connect] sets it; tests may too.
  bool online = false;

  Future<void>? _draining;
  bool _drainAgain = false;
  Timer? _retryTimer;
  Timer? _recoverTimer;
  Future<void>? _recovering;

  /// How long a reply whose stream was lost waits for Hermes to finish it
  /// before it is marked interrupted.
  static const lostTurnMaxAge = Duration(minutes: 30);

  /// How often a lost reply Hermes is still working on is looked for again.
  static const lostTurnPoll = Duration(seconds: 5);

  /// Sessions a chat screen shows now (session → bot, with how many screens
  /// show it): [reconcile] brings each in step with Hermes's transcript.
  final Map<String, ({String botId, int screens})> _openSessions = {};
  final Map<String, Future<int>> _backfills = {};

  /// The transcript sizes [backfillSession] reads, a bigger one only while
  /// the smaller showed nothing the thread already has.
  static const transcriptPages = [100, 500, 2000];
  StreamSubscription<void>? _outboxWatch;
  StreamSubscription<void>? _events;
  final Map<String, StreamSubscription<void>> _runStreams = {};

  // ---------------------------------------------------------------------------
  // Lifecycle

  /// (Re)connected: reconcile, start draining, and follow live streams.
  Future<void> connect() async {
    await ready;
    online = true;
    try {
      await reconcile();
    } on RemoteError catch (e) {
      _handleStreamError(e);
      if (e is OfflineError || e is AuthError) return;
    }
    _outboxWatch ??= outbox.watchAll().listen((_) => unawaited(drain()));
    await drain();
  }

  /// Offline or `paused`: stop sending and close every stream.
  Future<void> disconnect() async {
    online = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    _recoverTimer?.cancel();
    _recoverTimer = null;
    await _outboxWatch?.cancel();
    _outboxWatch = null;
    await _events?.cancel();
    _events = null;
    for (final s in _runStreams.values) {
      await s.cancel();
    }
    _runStreams.clear();
    // Work already under way (a send, a refresh, a transcript read) still
    // writes to the database: wait for it, so whoever disconnects (pause,
    // a machine switch, a test's teardown) can close the database after.
    await _settle([
      ?_draining,
      ?_inboxRefresh,
      ?_messagesRefresh,
      ..._backfills.values,
      ..._flushes.values,
    ]);
  }

  static Future<void> _settle(List<Future<Object?>> work) =>
      Future.wait(work.map((f) => f.then<void>((_) {}, onError: (_) {})));

  // ---------------------------------------------------------------------------
  // Outbox

  /// Sends due entries in order until the queue is empty or blocked
  /// (see [RetryPolicy] for the rules). Concurrent calls coalesce.
  Future<void> drain() {
    if (_draining != null) {
      _drainAgain = true;
      return _draining!;
    }
    return _draining = _drainLoop().whenComplete(() => _draining = null);
  }

  Future<void> _drainLoop() async {
    do {
      _drainAgain = false;
      DateTime? wake;
      // Answers first; a lane held on busy or backoff does not hold up the
      // next one. Offline or auth lost stops every lane.
      for (final lane in OutboxLane.values) {
        if (!online) break;
        final (:due, :offline) = await _drainLane(lane);
        if (due != null && (wake == null || due.isBefore(wake))) wake = due;
        if (offline) break;
      }
      if (wake != null && online) _scheduleRetry(wake);
    } while (_drainAgain && online);
  }

  /// Sends due entries of [lane] in order until it is empty or its head is
  /// blocked. Returns when the blocked head is next due, and whether the
  /// send failed for being offline.
  Future<({DateTime? due, bool offline})> _drainLane(OutboxLane lane) async {
    while (online) {
      final head = await outbox.head(lane);
      if (head == null) break;
      final due = head.nextAttemptAt;
      if (due != null && due.isAfter(_now())) {
        return (due: due, offline: false);
      }
      switch (await _send(head)) {
        case _Sent.next:
          continue;
        case _Sent.offline:
          return (due: null, offline: true);
        case _Sent.blocked:
          // Busy or backing off: the head now carries its next attempt time.
          final again = await outbox.head(lane);
          final next = again?.nextAttemptAt;
          final waits = next != null && next.isAfter(_now());
          return (due: waits ? next : null, offline: false);
      }
    }
    return (due: null, offline: false);
  }

  void _scheduleRetry(DateTime at) {
    _retryTimer?.cancel();
    _retryTimer = Timer(at.difference(_now()), () => unawaited(drain()));
  }

  /// Sends one entry and says what its lane may do next.
  Future<_Sent> _send(OutboxEntry e) async {
    final payload = decodePayload(e);
    try {
      await _dispatch(e, payload);
      await outbox.remove(e.id);
      return _Sent.next;
    } on OfflineError {
      return _Sent.offline;
    } on BusyError catch (b) {
      await outbox.markBusy(e, _now().add(b.retryAfter));
      return _Sent.blocked;
    } on AuthError {
      online = false;
      _onAuthLost?.call();
      return _Sent.blocked;
    } on RejectedError catch (r) {
      await outbox.markFailed(e);
      await _giveUp(e, payload, r.code);
      return _Sent.next;
    } on Object catch (_) {
      // TransientError, or anything unexpected: back off.
      final attempt = e.attempts + 1;
      if (attempt >= _policy.maxAttempts) {
        await outbox.markFailed(e);
        await _giveUp(e, payload, null);
        return _Sent.next;
      }
      await outbox.markRetry(e, _now().add(_policy.backoff(attempt, _random)));
      return _Sent.blocked;
    }
  }

  Future<void> _dispatch(OutboxEntry e, Map<String, Object?> p) async {
    switch (e.kind) {
      case OutboxKind.message:
        final botId = p['botId']! as String;
        final sessionId = p['sessionId']! as String;
        final (:text, :images) = await _withAttachments(
          e,
          p,
          p['content']! as String,
        );
        final turn = await _gateway.sendChatMessage(
          botId: botId,
          sessionId: sessionId,
          content: text,
          idempotencyKey: e.idempotencyKey,
          images: images,
        );
        await _setSent(p);
        // The reply streams into Drift while the outbox moves on. A cut
        // stream is finished from Hermes's transcript.
        unawaited(
          chat.record(turn, botId: botId, sessionId: sessionId).then((lost) {
            if (lost) {
              _scheduleRecovery(Duration.zero);
            } else {
              // Anything else said in the session meanwhile, if a screen
              // shows it.
              unawaited(_backfillIfOpen(botId, sessionId));
              // The reply ended: the next queued message goes.
              unawaited(_flushQuietly(sessionId));
            }
          }),
        );
      case OutboxKind.runCreate:
        final botId = p['botId']! as String;
        final sessionId = p['sessionId'] as String?;
        final (:text, :images) = await _withAttachments(
          e,
          p,
          p['input']! as String,
        );
        final run = await _gateway.createRun(
          botId: botId,
          sessionId: sessionId,
          input: text,
          idempotencyKey: e.idempotencyKey,
          images: images,
        );
        if (p['isChatTurn'] == true) {
          await runs.insertRemote(
            run,
            botId: botId,
            sessionId: sessionId,
            isChatTurn: true,
          );
          await _setSent(p, runId: run.runId);
        } else {
          await runs.confirmCreated(localRunId(e.idempotencyKey), run);
        }
        if (_events != null) {
          // Connected and following streams: follow the new run too.
          final row = await runs.run(run.runId);
          if (row != null) _attachRun(row);
        }
      case OutboxKind.resolve:
        final item = await _gateway.resolve(
          p['itemId']! as String,
          (p['body']! as Map).cast<String, Object?>(),
        );
        await inbox.applyRemote(item);
      case OutboxKind.stop:
        await _gateway.stopRun(p['botId']! as String, p['runId']! as String);
      default:
        throw RejectedError('unknown_outbox_kind:${e.kind}');
    }
  }

  /// The text and images an outbox message goes with: its files are
  /// uploaded first (each once: the path it got is kept in the entry and on
  /// the message, so a retry does not upload it again), then named in the
  /// text; its images are read and sent inline. A file that went away fails
  /// the message ([RejectedError] `attachment_missing`).
  Future<({String text, List<String> images})> _withAttachments(
    OutboxEntry e,
    Map<String, Object?> p,
    String text,
  ) async {
    var atts = ChatAttachment.decodeList(p['attachments']);
    if (atts.isEmpty) return (text: text, images: const <String>[]);
    final botId = p['botId']! as String;
    try {
      for (var i = 0; i < atts.length; i++) {
        final a = atts[i];
        if (a.isImage || a.remotePath != null) continue;
        final path = await _gateway.uploadFile(
          botId,
          name: a.name,
          bytes: await files.read(a),
        );
        atts = [...atts]..[i] = a.copyWith(remotePath: path);
        p['attachments'] = [for (final x in atts) x.toJson()];
        await outbox.updatePayload(e.id, p);
        final localId = p['localId'] as String?;
        if (localId != null) await messages.setAttachments(localId, atts);
      }
      final images = <String>[];
      for (final a in atts.where((a) => a.isImage)) {
        final bytes = await files.read(a);
        images.add(
          'data:${a.mime ?? 'image/jpeg'};base64,${base64Encode(bytes)}',
        );
      }
      return (
        text: textWithFiles(text, atts.where((a) => !a.isImage).toList()),
        images: images,
      );
    } on AttachmentUnreadable {
      throw const RejectedError('attachment_missing');
    }
  }

  /// A message (not the hidden intro turn, which has no row) was accepted.
  Future<void> _setSent(Map<String, Object?> p, {String? runId}) async {
    final localId = p['localId'] as String?;
    if (localId != null) {
      await messages.setStatus(localId, MessageStatus.sent, runId: runId);
    }
  }

  Future<void> _setFailed(Map<String, Object?> p) async {
    final localId = p['localId'] as String?;
    if (localId != null) {
      await messages.setStatus(localId, MessageStatus.failed);
    }
  }

  /// The entry failed for good: undo or settle its optimistic state.
  Future<void> _giveUp(OutboxEntry e, Map<String, Object?> p, String? code) {
    switch (e.kind) {
      case OutboxKind.message:
        return _setFailed(p);
      case OutboxKind.runCreate:
        if (p['isChatTurn'] == true) {
          return _setFailed(p);
        }
        return runs.setStatus(localRunId(e.idempotencyKey), RunStatus.failed);
      case OutboxKind.resolve:
        final id = p['itemId']! as String;
        return inbox.setStatus(id, switch (code) {
          // Someone else answered first: it is resolved either way.
          'already_resolved' => InboxStatus.resolved,
          'expired' => InboxStatus.expired,
          'unanswerable' => InboxStatus.unanswerable,
          _ => p['previousStatus'] as String? ?? InboxStatus.pending,
        });
      default:
        return Future.value();
    }
  }

  // ---------------------------------------------------------------------------
  // Busy sessions: stop, redirect, queue

  final Map<String, Future<void>> _flushes = {};

  /// Sends [sessionId]'s next queued message when nothing is on its way
  /// there and the queue is not paused. Called when a reply ends, on
  /// reconcile and after queueing; concurrent calls for one session coalesce.
  Future<void> flushQueue(String sessionId) =>
      _flushes[sessionId] ??= _flush(sessionId).whenComplete(() {
        _flushes.remove(sessionId);
      });

  /// [flushQueue] from a background trigger (a reply ended): a failure
  /// waits for the next trigger or reconcile.
  Future<void> _flushQuietly(String sessionId) =>
      flushQueue(sessionId).then((_) {}, onError: (Object _) {});

  Future<void> _flush(String sessionId) async {
    await ready;
    if (await queue.paused(sessionId)) return;
    if (await messages.busy(sessionId)) return;
    final next = await queue.next(sessionId);
    if (next == null || !await queue.remove(next.id)) return;
    await messages.send(
      serverId: next.serverId,
      botId: next.botId,
      sessionId: sessionId,
      content: next.content,
      attachments: ChatAttachment.decodeList(next.attachments),
    );
  }

  /// Sends [content] (and [attachments]) now: the user's message in a
  /// session that is not busy. A queue paused by a Stop flows again after it.
  Future<String> send({
    required String serverId,
    required String botId,
    required String sessionId,
    required String content,
    List<ChatAttachment> attachments = const [],
  }) async {
    await queue.setPaused(sessionId, false);
    return messages.send(
      serverId: serverId,
      botId: botId,
      sessionId: sessionId,
      content: content,
      attachments: attachments,
    );
  }

  /// Queues [content] behind the reply in progress (sent when it ends).
  Future<void> enqueue({
    required String serverId,
    required String botId,
    required String sessionId,
    required String content,
    List<ChatAttachment> attachments = const [],
  }) async {
    await queue.add(
      serverId: serverId,
      botId: botId,
      sessionId: sessionId,
      content: content,
      attachments: attachments,
    );
    // The reply may have ended meanwhile.
    await flushQueue(sessionId);
  }

  /// Stops the reply [runId] in [sessionId]. Queued messages wait (paused)
  /// until [resumeQueue]. A reply nobody reads from its stream (the stream
  /// was cut) ends as stopped at once; a live one ends when its stream says
  /// so. Throws [RemoteError] when the companion refused or could not be
  /// reached (409 `run_not_started`: the turn has no Hermes run yet).
  Future<void> stopTurn({
    required String botId,
    required String sessionId,
    required String runId,
  }) async {
    final hadQueue = await queue.next(sessionId) != null;
    if (hadQueue) await queue.setPaused(sessionId, true);
    try {
      await _gateway.stopRun(botId, runId);
    } on Object {
      if (hadQueue) await queue.setPaused(sessionId, false);
      rethrow;
    }
    if (!chat.isLive(runId)) await chat.finish(runId, stopped: true);
  }

  /// Lets a queue paused by a Stop flow again.
  Future<void> resumeQueue(String sessionId) async {
    await queue.setPaused(sessionId, false);
    await flushQueue(sessionId);
  }

  /// Redirects the reply [runId] with [text] (Hermes's steer): the text is
  /// shown as the user's, sent. Throws [RemoteError] when Hermes cannot take
  /// it now (the turn is not running yet or any more: 409).
  Future<void> steer({
    required String botId,
    required String sessionId,
    required String runId,
    required String text,
  }) async {
    await _gateway.steerRun(botId, runId, text);
    await messages.addSteer(sessionId, text);
  }

  /// Sends queued message [id] as a redirect of the running reply instead.
  /// It leaves the queue only once Hermes took it.
  Future<void> steerQueued({required int id, required String runId}) async {
    final q = await queue.byId(id);
    if (q == null) return;
    await steer(
      botId: q.botId,
      sessionId: q.sessionId,
      runId: runId,
      text: q.content,
    );
    await queue.remove(id);
  }

  // ---------------------------------------------------------------------------
  // Side chats

  /// Renames, pins or archives a side chat on Hermes, then here.
  Future<void> updateSideChat(
    String botId,
    String sessionId, {
    String? title,
    bool? pinned,
    bool? archived,
  }) async {
    await _gateway.updateSession(
      botId,
      sessionId,
      title: title,
      pinned: pinned,
      archived: archived,
    );
    await sideChats.change(
      botId,
      sessionId,
      title: title,
      pinned: pinned,
      archived: archived,
    );
  }

  /// Deletes a side chat on Hermes, then everything of it here. Its open
  /// requests go from the inbox (the companion dismissed them). Throws
  /// [RejectedError] with status 409 while the bot is replying in it.
  Future<void> deleteSideChat(String botId, String sessionId) async {
    await _gateway.deleteSession(botId, sessionId);
    await sideChats.forget(sessionId);
    try {
      await refreshInbox();
    } on RemoteError {
      // The next reconcile brings the inbox in step.
    }
  }

  // ---------------------------------------------------------------------------
  // Lost replies

  /// Finishes chat replies whose stream was cut (the app went to the
  /// background mid-turn) from Hermes's transcript: the companion read each
  /// turn to its end, so the answer is there once Hermes is done. Turns still
  /// running are looked for again every [lostTurnPoll] while online; past
  /// [lostTurnMaxAge] they are marked interrupted. Concurrent calls coalesce.
  Future<void> recoverTurns() =>
      _recovering ??= _recoverTurns().whenComplete(() => _recovering = null);

  Future<void> _recoverTurns() async {
    _recoverTimer?.cancel();
    _recoverTimer = null;
    final lost = await chat.lostTurns();
    if (lost.isEmpty) return;
    final bySession = <String, List<Run>>{};
    for (final run in lost) {
      final sid = run.sessionId;
      if (sid != null) (bySession[sid] ??= []).add(run);
    }
    for (final MapEntry(key: sid, value: runs) in bySession.entries) {
      final List<TranscriptRow> rows;
      try {
        rows = await _gateway.listSessionTranscript(runs.first.botId, sid);
      } on RemoteError {
        continue; // Offline or refused: the next reconcile tries again.
      }
      for (final run in runs) {
        final t = turnIn(rows, run.startedAt);
        if (t.reply != null) {
          await chat.applyRecovered(run.runId, recoveredTurn(t.reply!, t.span));
        }
      }
    }
    await chat.settleOrphans(maxAge: lostTurnMaxAge);
    if ((await chat.lostTurns()).isNotEmpty) _scheduleRecovery(lostTurnPoll);
    // Replies finished here free their sessions' queues.
    for (final sid in bySession.keys) {
      await flushQueue(sid);
    }
  }

  void _scheduleRecovery(Duration after) {
    if (!online) return; // connect() reconciles, which recovers.
    _recoverTimer?.cancel();
    _recoverTimer = Timer(after, () => unawaited(recoverTurns()));
  }

  // ---------------------------------------------------------------------------
  // Conversation sync

  /// A chat screen shows [sessionId]: bring it in step now, and on every
  /// [reconcile] (app resumed, network back) until [closeSession]. Returns
  /// how many messages the first backfill added; throws [RemoteError] when
  /// Hermes could not be read (the session stays open, so the next
  /// reconcile tries again).
  Future<int> openSession(String botId, String sessionId) {
    final open = _openSessions[sessionId];
    _openSessions[sessionId] = (
      botId: botId,
      screens: (open?.screens ?? 0) + 1,
    );
    return backfillSession(botId, sessionId);
  }

  /// Whether a chat screen shows [sessionId].
  bool isSessionOpen(String sessionId) => _openSessions.containsKey(sessionId);

  /// A chat screen showing [sessionId] closed.
  void closeSession(String sessionId) {
    final open = _openSessions[sessionId];
    if (open == null) return;
    if (open.screens <= 1) {
      _openSessions.remove(sessionId);
    } else {
      _openSessions[sessionId] = (botId: open.botId, screens: open.screens - 1);
    }
  }

  /// Adds to [sessionId] the messages Hermes has and the phone lacks (said
  /// on another device, or while the connection was down); see
  /// [MessagesRepository.mergeTranscript]. Reads the latest
  /// [transcriptPages] rows, more only while none of them is one the thread
  /// already has. Returns how many were added. Concurrent calls for one
  /// session coalesce.
  Future<int> backfillSession(String botId, String sessionId) =>
      _backfills[sessionId] ??= _backfill(botId, sessionId).whenComplete(() {
        // Not `=> remove(...)`: whenComplete would wait for the removed
        // future, this one.
        _backfills.remove(sessionId);
      });

  Future<int> _backfill(String botId, String sessionId) async {
    final known = {
      for (final m in await messages.session(sessionId))
        if (!m.id.startsWith('greeting:')) m.id,
    };
    var added = 0;
    for (final limit in transcriptPages) {
      final rows = await _gateway.listSessionTranscript(
        botId,
        sessionId,
        limit: limit,
      );
      final merged = await messages.mergeTranscript(sessionId, rows);
      added += merged.added;
      // The whole session read, a thread new to this phone (the latest are
      // enough), or the rows reach back to what the thread has: done.
      if (rows.length < limit ||
          known.isEmpty ||
          merged.matched.any(known.contains)) {
        break;
      }
    }
    return added;
  }

  Future<void> _backfillIfOpen(String botId, String sessionId) =>
      isSessionOpen(sessionId)
      ? _backfillQuietly(botId, sessionId)
      : Future.value();

  Future<void> _backfillQuietly(String botId, String sessionId) =>
      backfillSession(botId, sessionId).then(
        (_) {},
        // Offline or refused: the next reconcile tries again.
        onError: (Object e) {
          if (e is! RemoteError) throw e;
        },
      );

  // ---------------------------------------------------------------------------
  // Reconcile

  /// The reconcile steps of spec §8, in order.
  Future<void> reconcile() async {
    // Chat-stream replies whose stream was lost: too old ones are given up,
    // the rest are finished from Hermes's transcript (below).
    await chat.settleOrphans(maxAge: lostTurnMaxAge);
    // 1. Capabilities, for chatTransport.
    final caps = await _gateway.getCapabilities();
    await servers.applyCapabilities(_serverId, caps);
    // 2. The inbox, and messages bots sent on their own while the app was away.
    await refreshInbox();
    await refreshBotMessages();
    await recoverTurns();
    // Open conversations: what was said while the app was away.
    for (final e in [..._openSessions.entries]) {
      await _backfillQuietly(e.value.botId, e.key);
    }
    // 3. Every local run that is not terminal.
    for (final run in await runs.activeRuns()) {
      try {
        await runs.applyRemote(await _gateway.getRun(run.botId, run.runId));
      } on OfflineError {
        rethrow;
      } on AuthError {
        rethrow;
      } on RejectedError catch (r) {
        if (r.status == 404) await runs.setStatus(run.runId, RunStatus.lost);
      } on Object catch (_) {
        // A 5xx or timeout for one run: keep it as stored and carry on, so
        // its stream is still reattached (step 4, which brings it up to date)
        // and /events is still followed (step 5).
      }
    }
    // 4. Reattach the run streams from their stored lastEventId.
    for (final run in await runs.activeRuns()) {
      _attachRun(run);
    }
    // 5. /events from events.lastSeq.
    await _subscribeEvents();
    // Messages queued before the app closed, in sessions no longer busy.
    for (final sid in await queue.sessions()) {
      await flushQueue(sid);
    }
  }

  Future<void>? _inboxRefresh;
  bool _inboxDirty = false;

  /// `GET /inbox` merged into Drift. Calls during a refresh coalesce into
  /// one more refresh.
  Future<void> refreshInbox() {
    if (_inboxRefresh != null) {
      _inboxDirty = true;
      return _inboxRefresh!;
    }
    Future<void> loop() async {
      do {
        _inboxDirty = false;
        await inbox.mergePending(await _gateway.getPendingInbox());
      } while (_inboxDirty);
    }

    return _inboxRefresh = loop().whenComplete(() => _inboxRefresh = null);
  }

  Future<void>? _messagesRefresh;
  bool _messagesDirty = false;

  final _previews = <String, Future<void>>{};

  /// Loads [botId]'s Bot Chat for its preview on Chats when this phone has
  /// not opened it yet: finds (or makes) the session and backfills its
  /// transcript. Once per bot; a failure lets the next call try again.
  Future<void> previewBotChat(String botId) => _previews[botId] ??=
      () async {
        await ready;
        final id = await _botChatSession(botId);
        if (id != null) await backfillSession(botId, id);
      }().onError<Object>((_, _) {
        _previews.remove(botId);
      });

  /// The session id of [botId]'s Bot Chat, stored on first use; null when
  /// the bot no longer exists on the server.
  Future<String?> _botChatSession(String botId) async {
    final stored = await servers.mainSession(botId);
    if (stored != null) return stored.id;
    final String id;
    try {
      id = await _gateway.openBotChat(botId);
    } on RejectedError catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
    if (!(await servers.bots(_serverId)).any((b) => b.id == botId)) {
      // Named properly when the bot list is next read.
      await servers.upsertBot(Bot(id: botId, serverId: _serverId, name: botId));
    }
    await servers.upsertSession(
      Session(
        id: id,
        botId: botId,
        isMain: true,
        pinned: false,
        archived: false,
      ),
    );
    return id;
  }

  /// `GET /messages` after the stored cursor, each message into its bot's
  /// Bot Chat as a message from the bot. A bot whose Bot Chat this phone has
  /// not opened yet gets it opened (`POST /bots/{id}/bot-chat`), so one bot
  /// never holds back the others' messages; a deleted bot's message is
  /// skipped. Offline or refused, the cursor stops there until next time.
  /// Calls during a refresh coalesce into one more refresh.
  Future<void> refreshBotMessages() {
    if (_messagesRefresh != null) {
      _messagesDirty = true;
      return _messagesRefresh!;
    }
    Future<void> loop() async {
      await ready;
      do {
        _messagesDirty = false;
        var after = await settings.messagesAfter(_serverId);
        for (;;) {
          final page = await _gateway.listMessages(after: after);
          if (page.isEmpty) break;
          var placed = true;
          for (final m in page) {
            final String? sessionId;
            try {
              sessionId = await _botChatSession(m.botId);
            } on RemoteError {
              // Offline or refused for now: try again on the next refresh.
              placed = false;
              break;
            }
            // null: the bot is gone, and its message with it.
            if (sessionId != null) {
              await messages.insertBotMessage(sessionId, m);
            }
            after = m.id;
            await settings.setMessagesAfter(_serverId, after);
          }
          if (!placed) break;
        }
      } while (_messagesDirty);
    }

    return _messagesRefresh = loop().whenComplete(
      () => _messagesRefresh = null,
    );
  }

  void _attachRun(Run run) {
    if (!online || _runStreams.containsKey(run.runId)) return;
    final id = run.runId;
    _runStreams[id] = _gateway
        .runEvents(run.botId, id, lastEventId: run.lastEventId)
        .asyncMap((event) async {
          await runs.applyStreamEvent(id, event);
          final now = await runs.run(id);
          if (now != null && RunStatus.isTerminal(now.status)) {
            if (now.isChatTurn && now.sessionId != null) {
              unawaited(_backfillIfOpen(now.botId, now.sessionId!));
              unawaited(_flushQuietly(now.sessionId!));
            }
            // Not awaited: this runs inside the subscription being cancelled.
            final sub = _runStreams.remove(id);
            if (sub != null) unawaited(sub.cancel());
          }
        })
        .listen(null, onError: _handleStreamError);
  }

  Future<void> _subscribeEvents() async {
    await _events?.cancel();
    final lastSeq = await settings.lastSeq(_serverId);
    // disconnect() (paused, offline) may have run during the awaits above:
    // no socket may open after it.
    if (!online) return;
    _events = _gateway
        .events(lastSeq: lastSeq)
        .asyncMap(handleCompanionEvent)
        .listen(null, onError: _handleStreamError);
  }

  /// Applies one `/events` event, then stores its seq (so a crash before the
  /// store replays it, and every handler is idempotent).
  Future<void> handleCompanionEvent(CompanionStreamEvent event) async {
    switch (event) {
      case CompanionReset():
        // The stored seq was pruned: forget it and redo step 2.
        await settings.clearLastSeq(_serverId);
        await refreshInbox();
        // The open connection would reconnect from the pruned seq and be
        // reset again: reopen it from the start. Not awaited: this runs
        // inside the subscription being replaced.
        if (online) unawaited(_subscribeEvents());
      case CompanionEventMessage(:final seq, :final kind, :final payload):
        final runId = payload['runId'] as String?;
        switch (kind) {
          case 'approval.requested' || 'clarify.requested':
            if (runId != null) await _setRunStatus(runId, RunStatus.waiting);
            await refreshInbox();
          case 'approval.resolved' || 'clarify.resolved':
            if (runId != null) await _setRunStatus(runId, RunStatus.running);
            await refreshInbox();
          case 'approval.expired' || 'inbox.changed':
            await refreshInbox();
          case 'run.completed':
            if (runId != null) await _setRunStatus(runId, RunStatus.completed);
          case 'run.stopped':
            if (runId != null) await _setRunStatus(runId, RunStatus.stopped);
          case 'run.failed':
            if (runId != null) {
              // A chat turn nobody reads the stream of (the app was away)
              // shows as failed now, not as still replying.
              final run = await runs.run(runId);
              if (run != null && run.isChatTurn && !chat.isLive(runId)) {
                await chat.finish(runId, failed: true);
              }
              await _setRunStatus(
                runId,
                payload['reason'] == 'lost' ? RunStatus.lost : RunStatus.failed,
              );
            }
            await refreshInbox(); // the failure item
          case 'message.created':
            await refreshBotMessages();
          case 'appearance.changed':
            _appearance.add(payload['botId'] as String? ?? '');
          case 'pairing.changed':
            _pairing.add(payload['botId'] as String? ?? '');
          case 'device.revoked':
            online = false;
            _onAuthLost?.call();
        }
        await settings.setLastSeq(_serverId, seq);
    }
  }

  Future<void> _setRunStatus(String runId, String status) async {
    final run = await runs.run(runId);
    if (run == null || RunStatus.isTerminal(run.status)) return;
    await runs.setStatus(runId, status);
  }

  void _handleStreamError(Object error) {
    if (error is AuthError) {
      online = false;
      _onAuthLost?.call();
    }
    // Other stream errors: core/sse reconnects with backoff on its own.
  }
}

/// What a lane may do after one send.
enum _Sent {
  /// Sent, or failed for good: move on to the next entry.
  next,

  /// Busy, backing off, or auth lost: the lane waits.
  blocked,

  /// Offline: every lane waits.
  offline,
}
