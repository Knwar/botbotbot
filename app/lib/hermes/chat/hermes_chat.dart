import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

import '../backend/hermes_backend.dart';
import '../hermes_errors.dart';
import '../rest/hermes_rest.dart';
import '../socket/hermes_socket.dart';

/// How a chat session is created on Hermes: as a chat of Hermes's own app
/// (`gui`), so it is an ordinary conversation the desktop app shows too.
const chatSource = 'gui';

/// The source Hermes stores the app's (and its desktop app's) chats under.
const appChatSource = 'local';

/// The title of a bot's always-on conversation (Hermes's own "Bot Chat").
const botChatTitle = 'Bot Chat';

/// The run key a chat turn is recorded under in the app:
/// `chat:<session>:<admission>`. Hermes calls an accepted message an admission.
String turnKey(String sessionId, String admissionId) =>
    'chat:$sessionId:$admissionId';

/// The session and admission of a [turnKey], or null.
({String sessionId, String admissionId})? parseTurnKey(String runId) {
  if (!runId.startsWith('chat:')) return null;
  final rest = runId.substring(5);
  final i = rest.lastIndexOf(':');
  if (i <= 0 || i == rest.length - 1) return null;
  return (sessionId: rest.substring(0, i), admissionId: rest.substring(i + 1));
}

/// An approval or a question Hermes is waiting on, in one session.
class HermesPrompt {
  HermesPrompt({
    required this.bot,
    required this.sessionId,
    required this.data,
    required this.seenAt,
    this.admissionId,
    this.live = false,
  });

  final String bot;
  final String sessionId;

  /// Hermes's prompt as it sent it: `kind` (`approval` | `clarify`),
  /// `prompt_id`, `execution_generation`, `command`, `description`,
  /// `choices`, `question`, `timeout_s`.
  final Map<String, Object?> data;
  final DateTime seenAt;

  /// Seen as it was asked ([seenAt] is when Hermes asked), not first found
  /// on an attach.
  final bool live;

  /// The message (admission) whose turn asks, when known.
  String? admissionId;

  String get kind => data['kind'] == 'clarify' ? 'clarify' : 'approval';
  String get promptId => '${data['prompt_id']}';
  int get generation => data['execution_generation'] is int
      ? data['execution_generation']! as int
      : 0;

  /// The app's id for it: short (the contract caps it at 64), the same on
  /// every read.
  String get itemId => promptItemId(bot, sessionId, promptId);
}

/// The inbox id of prompt [promptId] in [sessionId] of [bot].
String promptItemId(String bot, String sessionId, String promptId) =>
    'hx${crypto.sha256.convert(utf8.encode('$bot|$sessionId|$promptId')).toString().substring(0, 40)}';

/// A session this phone follows on the socket.
class _Session {
  _Session(this.bot, this.id);

  final String bot;
  final String id;

  /// The `gateway.ready` payload of the connection it is attached on (each
  /// connection has its own): attached when it is the socket's current one.
  Object? attachedTo;
  Future<void>? attaching;
  String? epoch;
  int lastSeq = 0;
  int generation = 0;
  int revision = 0;
  bool running = false;
  List<Map<String, Object?>> pending = const [];
  final prompts = <String, HermesPrompt>{};
  final turns = <_Turn>{};
  Map<String, Object?> info = const {};
}

/// One message's turn, followed on the socket until `message.complete`.
class _Turn {
  _Turn(this.session);

  final _Session session;
  String? admissionId;
  final controller = StreamController<HermesEvent>();

  /// Events that came before the admission was known.
  final early = <HermesEvent>[];

  bool get done => controller.isClosed;

  void offer(HermesEvent e) {
    if (done) return;
    final adm = admissionId;
    if (adm == null) {
      early.add(e);
      return;
    }
    if (admissionOf(e) != adm) return;
    controller.add(e);
    if (e.type == 'message.complete') unawaited(controller.close());
  }

  void start(String admission) {
    admissionId = admission;
    for (final e in early) {
      offer(e);
    }
    early.clear();
  }

  void fail(Object error) {
    if (done) return;
    controller.addError(error);
    unawaited(controller.close());
  }
}

/// The admission an event belongs to (its frame, or its payload for
/// `message.complete`).
String? admissionOf(HermesEvent e) {
  final a = e.params['admission_id'];
  if (a is String) return a;
  final p = e.payload;
  return p is Map && p['admission_id'] is String
      ? p['admission_id']! as String
      : null;
}

/// The chat side of one Hermes machine, over its one shared `/api/ws`
/// socket (the protocol Hermes's desktop app speaks, `hermes-gateway-v1`):
///
/// - A session is followed once it is attached on the open connection
///   (`session.resume`); Hermes then sends its events. After the socket
///   comes back, followed sessions catch up first (`session.events.since`
///   from the last event seen; Hermes keeps 512 events per session, in
///   memory), then attach again.
/// - [send] submits a message (`prompt.submit`, de-duplicated by its
///   `submission_id`) and streams that message's turn until
///   `message.complete`. A turn whose events cannot be caught up ends with an
///   error: the app then finishes it from the transcript.
/// - The prompts Hermes waits on (approvals, questions) are kept per session
///   from the attach and the events; [changes] says when they or the bot's
///   sessions moved.
///
/// One per machine: [HermesChat.of].
class HermesChat {
  HermesChat(this._ctx, {this.reconnectGrace = const Duration(seconds: 90)}) {
    _stateSub = _ctx.socket.states.listen(_onState);
    _eventSub = _ctx.socket.events.listen(_onEvent);
  }

  static final _instances = Expando<HermesChat>();

  /// The machine's chat.
  static HermesChat of(HermesContext ctx) =>
      _instances[ctx] ??= HermesChat(ctx);

  final HermesContext _ctx;

  /// How long followed turns wait for a dropped socket to come back (not
  /// counting the app in the background) before they end with an error.
  final Duration reconnectGrace;

  late final StreamSubscription<HermesSocketState> _stateSub;
  late final StreamSubscription<HermesEvent> _eventSub;
  final _sessions = <String, _Session>{};
  final _changes = StreamController<String>.broadcast();
  Timer? _grace;

  HermesSocket get socket => _ctx.socket;
  HermesRest get rest => _ctx.rest;

  /// `inbox.changed` (a prompt came or went) and `sessions.changed` (a bot's
  /// sessions moved on Hermes: a new task result, another device's chat).
  Stream<String> get changes => _changes.stream;

  /// The bot a followed session belongs to, if known.
  String? botOf(String sessionId) => _sessions[sessionId]?.bot;

  /// What the session's last attach said (`model`, `reasoning_effort`, ...).
  Map<String, Object?> infoOf(String sessionId) =>
      _sessions[sessionId]?.info ?? const {};

  /// The session's revision and execution generation, as last seen.
  ({int revision, int generation})? fencesOf(String sessionId) {
    final s = _sessions[sessionId];
    return s == null ? null : (revision: s.revision, generation: s.generation);
  }

  _Session _session(String bot, String sid) {
    final s = _sessions[sid];
    if (s != null && s.bot == bot) return s;
    return _sessions[sid] = _Session(bot, sid);
  }

  static Map<String, Object?> _profile(String bot) => {'profile': bot};

  // ---------------------------------------------------------------------------
  // Sessions

  /// A new chat of [bot] (attached).
  Future<Map<String, Object?>> create(
    String bot, {
    String? title,
    bool hidden = false,
  }) async {
    final snap = await socket.callMap('session.create', {
      ..._profile(bot),
      'source': chatSource,
      'title': ?title,
      if (hidden) 'hidden': true,
    });
    final sid = snap['session_id'];
    if (sid is! String || sid.isEmpty) {
      throw const HermesProtocolError('session.create: no session_id');
    }
    _apply(_session(bot, sid), snap, socket.readyPayload);
    return snap;
  }

  /// The session titled [title] in [bot], or null.
  Future<String?> findTitled(String bot, String title) async {
    try {
      final snap = await socket.callMap('session.resume', {
        ..._profile(bot),
        'title': title,
        'omit_messages': true,
      });
      final sid = snap['session_id'];
      if (sid is! String) return null;
      _apply(_session(bot, sid), snap, socket.readyPayload);
      return sid;
    } on HermesRpcError catch (e) {
      if (_reason(e) == 'not_found') return null;
      rethrow;
    }
  }

  /// Attaches [sid] of [bot] on the open connection, unless it already is.
  /// A session with turns followed catches up first. [force]: attach again.
  Future<void> attach(String bot, String sid, {bool force = false}) {
    final s = _session(bot, sid);
    if (!force && _attached(s)) return Future.value();
    return s.attaching ??= _attach(s).whenComplete(() => s.attaching = null);
  }

  bool _attached(_Session s) =>
      s.attachedTo != null &&
      identical(s.attachedTo, socket.readyPayload) &&
      socket.state == HermesSocketState.ready;

  Future<void> _attach(_Session s) async {
    final followed = s.turns.any((t) => !t.done);
    if (followed && s.epoch != null) {
      if (!await _catchUp(s)) {
        _failTurns(s, const HermesSocketClosed('events lost while away'));
      }
    }
    final Map<String, Object?> snap;
    try {
      snap = await socket.callMap('session.resume', {
        ..._profile(s.bot),
        'session_id': s.id,
        'omit_messages': true,
      });
    } on HermesRpcError catch (e) {
      if (_reason(e) == 'not_found') {
        _failTurns(s, e);
        throw const HermesProblem(404, 'session_not_found');
      }
      rethrow;
    }
    final epochBefore = s.epoch;
    _apply(s, snap, socket.readyPayload);
    if (epochBefore != null && epochBefore != s.epoch) {
      // Hermes restarted: the turns' events are gone.
      _failTurns(s, const HermesSocketClosed('Hermes restarted'));
    }
    final pendingIds = {for (final p in s.pending) p['admission_id']};
    for (final t in [...s.turns]) {
      // A followed message that finished while the phone was away and whose
      // end the catch-up did not bring: the transcript has it.
      if (t.admissionId != null && !pendingIds.contains(t.admissionId)) {
        t.fail(const HermesSocketClosed('the turn ended while away'));
        s.turns.remove(t);
      }
    }
  }

  void _apply(_Session s, Map<String, Object?> snap, Object? connection) {
    s.attachedTo = connection;
    final epoch = snap['replay_epoch'];
    final last = snap['last_sequence'];
    if (epoch is String) {
      if (epoch != s.epoch) {
        s.epoch = epoch;
        s.lastSeq = last is int ? last : 0;
      } else if (last is int && last > s.lastSeq) {
        s.lastSeq = last;
      }
    }
    if (snap['execution_generation'] case final int g) s.generation = g;
    if (snap['revision'] case final int r) s.revision = r;
    s.running = snap['running'] == true;
    s.pending = [
      for (final p in (snap['pending'] as List?) ?? const [])
        if (p is Map) p.cast<String, Object?>(),
    ];
    if (snap['info'] case final Map<Object?, Object?> info) {
      s.info = info.cast<String, Object?>();
    }
    final started = s.pending
        .where((p) => p['status'] == 'started')
        .map((p) => p['admission_id'])
        .whereType<String>()
        .firstOrNull;
    final now = _ctx.now();
    final fresh = <String, HermesPrompt>{};
    for (final p in (snap['prompts'] as List?) ?? const []) {
      if (p is! Map || p['prompt_id'] is! String) continue;
      final id = p['prompt_id']! as String;
      final known = s.prompts[id];
      fresh[id] = HermesPrompt(
        bot: s.bot,
        sessionId: s.id,
        data: p.cast<String, Object?>(),
        seenAt: known?.seenAt ?? now,
        admissionId: known?.admissionId ?? started,
        live: known?.live ?? false,
      );
    }
    final changed =
        fresh.length != s.prompts.length ||
        fresh.keys.any((k) => !s.prompts.containsKey(k));
    for (final id in [...s.prompts.keys]) {
      if (!fresh.containsKey(id)) _settle(s, id);
    }
    s.prompts.addAll(fresh);
    if (changed) _changed('inbox.changed');
  }

  /// Replays what [s] missed. False when Hermes no longer has it all.
  Future<bool> _catchUp(_Session s) async {
    final Map<String, Object?> r;
    try {
      r = await socket.callMap('session.events.since', {
        ..._profile(s.bot),
        'session_id': s.id,
        'last_sequence': s.lastSeq,
        'replay_epoch': ?s.epoch,
      });
    } on HermesRpcError {
      return false;
    }
    if (r['snapshot_required'] == true || r['truncated'] == true) return false;
    for (final f in (r['events'] as List?) ?? const []) {
      if (f is! Map || f['type'] is! String) continue;
      _onEvent(
        HermesEvent(
          f['type']! as String,
          sessionId: s.id,
          payload: f['payload'],
          params: f.cast<String, Object?>(),
        ),
      );
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Turns

  /// Sends [text] to [sid] and follows the message's turn. Completes once
  /// Hermes took it, with the admission id and the turn's events (ending
  /// with `message.complete`). A send Hermes already took (the same
  /// [submissionId]) follows that one.
  Future<({String admissionId, Stream<HermesEvent> events})> send({
    required String bot,
    required String sid,
    required String text,
    required String submissionId,
    List<Map<String, Object?>> attachments = const [],
  }) async {
    final s = _session(bot, sid);
    await attach(bot, sid);
    final turn = _Turn(s);
    s.turns.add(turn);
    turn.controller.done.whenComplete(() => s.turns.remove(turn)).ignore();
    final params = {
      ..._profile(bot),
      'session_id': sid,
      'text': text,
      'submission_id': submissionId,
      if (attachments.isNotEmpty) 'attachments': attachments,
    };
    Map<String, Object?> r;
    try {
      r = await _withAttach(s, () => socket.callMap('prompt.submit', params));
    } on HermesRpcError catch (e) {
      if (_reason(e) != 'admission_conflict') {
        s.turns.remove(turn);
        rethrow;
      }
      // Hermes took this message before (its answer was lost): follow it.
      await attach(bot, sid, force: true);
      final again = s.pending
          .where((p) => p['input_id'] == submissionId)
          .firstOrNull;
      if (again == null) {
        // It already ran: the transcript has the reply.
        turn.fail(const HermesSocketClosed('the message already ran'));
        return (admissionId: submissionId, events: turn.controller.stream);
      }
      r = again;
    } on Object {
      s.turns.remove(turn);
      rethrow;
    }
    final admission = r['admission_id'];
    if (admission is! String) {
      s.turns.remove(turn);
      throw const HermesProtocolError('prompt.submit: no admission_id');
    }
    turn.start(admission);
    if (!s.pending.any((p) => p['admission_id'] == admission)) {
      s.pending = [
        ...s.pending,
        {
          'admission_id': admission,
          'input_id': submissionId,
          'status': r['status'],
        },
      ];
    }
    if (r['status'] == 'terminal') {
      turn.fail(const HermesSocketClosed('the message already ran'));
    }
    return (admissionId: admission, events: turn.controller.stream);
  }

  /// Follows an admission already sent (a task started earlier). Its events
  /// from now on; ends at once with an error when it is not pending any more.
  Future<Stream<HermesEvent>> follow(
    String bot,
    String sid,
    String admissionId,
  ) async {
    final s = _session(bot, sid);
    await attach(bot, sid);
    final turn = _Turn(s)..start(admissionId);
    s.turns.add(turn);
    turn.controller.done.whenComplete(() => s.turns.remove(turn)).ignore();
    if (!s.pending.any((p) => p['admission_id'] == admissionId)) {
      turn.fail(const HermesSocketClosed('the message already ran'));
    }
    return turn.controller.stream;
  }

  /// The admission's receipt (`prompt.receipt`): `status` `queued` |
  /// `started` | `unknown` | `terminal`, and `outcome`.
  Future<Map<String, Object?>> receipt(
    String bot,
    String sid,
    String admissionId,
  ) async {
    final s = _session(bot, sid);
    await attach(bot, sid);
    return _withAttach(
      s,
      () => socket.callMap('prompt.receipt', {
        ..._profile(bot),
        'session_id': sid,
        'admission_id': admissionId,
      }),
    );
  }

  /// Stops [admissionId]: a queued message is withdrawn, a running turn is
  /// interrupted (`prompt.cancel`).
  Future<void> stop(String bot, String sid, String admissionId) async {
    final s = _session(bot, sid);
    await attach(bot, sid);
    await _withAttach(
      s,
      () => socket.callMap('prompt.cancel', {
        ..._profile(bot),
        'session_id': sid,
        'admission_id': admissionId,
      }),
    );
  }

  /// Adds [text] to the running turn of [sid] (`session.steer`). Throws
  /// [HermesProblem] 409 when Hermes cannot take it now.
  Future<void> steer(String bot, String sid, String text) async {
    final s = _session(bot, sid);
    await attach(bot, sid);
    final Map<String, Object?> r;
    try {
      r = await _withAttach(
        s,
        () => socket.callMap('session.steer', {
          'session_id': sid,
          'execution_generation': s.generation,
          'text': text,
          ..._profile(bot),
        }),
      );
    } on HermesRpcError catch (e) {
      final reason = _reason(e);
      if (reason == 'stale_generation' ||
          reason == 'session_idle' ||
          reason == 'not_running') {
        throw const HermesProblem(409, 'run_not_running');
      }
      rethrow;
    }
    if (r['status'] == 'rejected') {
      throw const HermesProblem(409, 'steer_rejected');
    }
  }

  /// Puts a photo ([dataUrl], a `data:` URL) on the machine for the next
  /// message of [sid] (`image.attach_bytes`). Returns the attachment
  /// `prompt.submit` takes: `{path, mime}`.
  Future<Map<String, Object?>> attachImage(
    String bot,
    String sid,
    String dataUrl,
  ) async {
    final s = _session(bot, sid);
    await attach(bot, sid);
    // Says this connection names its attachments in each message (as
    // Hermes's own apps do), so Hermes does not also add staged photos to
    // a later message on its own.
    if (!identical(_described, socket.readyPayload)) {
      await socket.call('runtime.describe', const {});
      _described = socket.readyPayload;
    }
    final r = await _withAttach(
      s,
      () => socket.callMap('image.attach_bytes', {
        ..._profile(bot),
        'session_id': sid,
        'content_base64': dataUrl,
      }),
    );
    final path = r['path'];
    if (path is! String) {
      throw const HermesProtocolError('image.attach_bytes: no path');
    }
    return {'path': path, 'mime': r['mime'] ?? 'image/png'};
  }

  Object? _described;

  /// Runs [call], attaching again once when Hermes says this connection is
  /// not attached to the session (it reconnected meanwhile).
  Future<T> _withAttach<T>(_Session s, Future<T> Function() call) async {
    try {
      return await call();
    } on HermesRpcError catch (e) {
      if (_reason(e) != 'permission_denied') rethrow;
      await attach(s.bot, s.id, force: true);
      return call();
    }
  }

  void _failTurns(_Session s, Object error) {
    for (final t in [...s.turns]) {
      t.fail(error);
    }
    s.turns.clear();
  }

  // ---------------------------------------------------------------------------
  // Prompts

  /// Every prompt Hermes waits on, in every bot: the sessions
  /// `session.active_list` says are waiting, attached (which also follows
  /// them from now on), and the ones already followed.
  Future<List<HermesPrompt>> prompts(Iterable<String> bots) async {
    await Future.wait([
      for (final bot in bots)
        () async {
          final r = await socket.callMap('session.active_list', _profile(bot));
          for (final row in (r['sessions'] as List?) ?? const []) {
            if (row is! Map || row['status'] != 'waiting') continue;
            final sid = row['id'];
            if (sid is! String) continue;
            try {
              await attach(bot, sid, force: true);
            } on HermesProblem {
              // Gone meanwhile.
            }
          }
        }(),
    ]);
    return [
      for (final s in _sessions.values)
        if (bots.contains(s.bot)) ...s.prompts.values,
    ];
  }

  /// Prompts answered or withdrawn lately (the last 200), by item id: an
  /// answer to one of these is too late.
  final _gone = <String, HermesPrompt>{};

  /// Takes prompt [id] of [s] off the open ones. True when it was open.
  bool _settle(_Session s, Object? id) {
    final p = s.prompts.remove(id);
    if (p == null) return false;
    _gone.remove(p.itemId);
    _gone[p.itemId] = p;
    if (_gone.length > 200) _gone.remove(_gone.keys.first);
    return true;
  }

  /// A prompt answered or withdrawn lately, by item id.
  HermesPrompt? settledByItem(String itemId) => _gone[itemId];

  /// The prompt with [itemId], from what is followed now.
  HermesPrompt? promptByItem(String itemId) {
    for (final s in _sessions.values) {
      for (final p in s.prompts.values) {
        if (p.itemId == itemId) return p;
      }
    }
    return null;
  }

  /// Answers [prompt]: `approval.respond` with [choice], or
  /// `clarify.respond` with [answer]. True when this answer resolved it,
  /// false when it was already answered (or its turn ended).
  Future<bool> respond(
    HermesPrompt prompt, {
    String? choice,
    String? answer,
  }) async {
    final s = _session(prompt.bot, prompt.sessionId);
    await attach(prompt.bot, prompt.sessionId);
    final params = {
      ..._profile(prompt.bot),
      'session_id': prompt.sessionId,
      'execution_generation': prompt.generation,
      'prompt_id': prompt.promptId,
      if (prompt.kind == 'clarify')
        'answer': answer ?? ''
      else
        'choice': ?choice,
    };
    try {
      final r = await _withAttach(
        s,
        () => socket.callMap(
          prompt.kind == 'clarify' ? 'clarify.respond' : 'approval.respond',
          params,
        ),
      );
      _settle(s, prompt.promptId);
      _changed('inbox.changed');
      return r['status'] == 'resolved';
    } on HermesRpcError catch (e) {
      if (_reason(e) == 'stale_generation') {
        _settle(s, prompt.promptId);
        return false;
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Socket

  void _onState(HermesSocketState state) {
    switch (state) {
      case HermesSocketState.ready:
        _grace?.cancel();
        _grace = null;
        for (final s in [..._sessions.values]) {
          if (s.turns.any((t) => !t.done)) {
            attach(s.bot, s.id, force: true).ignore();
          }
        }
      // Idle comes between the background and reopening, and after a
      // refused sign-in: either way the grace decides.
      case HermesSocketState.waiting ||
          HermesSocketState.connecting ||
          HermesSocketState.idle:
        _grace ??= Timer(reconnectGrace, () {
          _grace = null;
          if (socket.state == HermesSocketState.ready) return;
          for (final s in _sessions.values) {
            _failTurns(
              s,
              const HermesSocketClosed('the socket did not return'),
            );
          }
        });
      case HermesSocketState.paused:
        // In the background: turns wait for the app to come back.
        _grace?.cancel();
        _grace = null;
      case HermesSocketState.closed:
        _grace?.cancel();
        _grace = null;
        for (final s in _sessions.values) {
          _failTurns(s, const HermesSocketClosed('the socket closed'));
        }
    }
  }

  void _onEvent(HermesEvent e) {
    if (e.type == 'sessions.changed') {
      _changed('sessions.changed');
      return;
    }
    final sid = e.sessionId;
    final s = sid == null ? null : _sessions[sid];
    if (s == null) return;
    final seq = e.seq;
    final epoch = e.params['replay_epoch'];
    if (seq != null) {
      if (epoch is String && epoch == s.epoch && seq <= s.lastSeq) return;
      if (epoch is String) s.epoch = epoch;
      s.lastSeq = seq;
    }
    if (e.params['execution_generation'] case final int g when g > 0) {
      s.generation = g;
    }
    final payload = e.payload is Map
        ? (e.payload! as Map).cast<String, Object?>()
        : const <String, Object?>{};
    switch (e.type) {
      case 'approval.request' || 'clarify.request':
        final id = payload['prompt_id'];
        if (id is String) {
          s.prompts[id] = HermesPrompt(
            bot: s.bot,
            sessionId: s.id,
            data: payload,
            seenAt: _ctx.now(),
            admissionId: admissionOf(e),
            live: true,
          );
          _changed('inbox.changed');
        }
      case 'approval.settled' || 'clarify.settled':
        if (_settle(s, payload['prompt_id'])) {
          _changed('inbox.changed');
        }
      case 'approval.cancelled':
        var gone = false;
        for (final id in (payload['request_ids'] as List?) ?? const []) {
          gone = _settle(s, id) || gone;
        }
        if (gone) _changed('inbox.changed');
      case 'message.start':
        s.running = true;
      case 'message.complete':
        s.running = false;
        // A turn's prompts end with it.
        var gone = false;
        for (final id in [...s.prompts.keys]) {
          gone = _settle(s, id) || gone;
        }
        if (gone) _changed('inbox.changed');
        s.pending = [
          for (final p in s.pending)
            if (p['admission_id'] != admissionOf(e)) p,
        ];
    }
    for (final t in [...s.turns]) {
      t.offer(e);
    }
  }

  void _changed(String kind) {
    if (!_changes.isClosed) _changes.add(kind);
  }

  Future<void> close() async {
    await _stateSub.cancel();
    await _eventSub.cancel();
    _grace?.cancel();
    for (final s in _sessions.values) {
      _failTurns(s, const HermesSocketClosed('closed'));
    }
    await _changes.close();
  }
}

/// The refusal reason of a Hermes RPC error (`error.data.reason`, else its
/// message).
String? hermesRefusal(HermesRpcError e) {
  final d = e.data;
  if (d is Map && d['reason'] is String) return d['reason'] as String;
  return e.message;
}

String? _reason(HermesRpcError e) => hermesRefusal(e);
