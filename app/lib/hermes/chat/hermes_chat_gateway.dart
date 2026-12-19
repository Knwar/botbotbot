import 'dart:async';
import 'dart:convert';

import '../../data/remote/companion_gateway.dart';
import '../../data/remote/dio_companion_gateway.dart';
import '../backend/hermes_backend.dart';
import '../hermes_errors.dart';
import '../socket/hermes_socket.dart';
import 'hermes_chat.dart';

/// [CompanionGateway] for a Hermes machine: the chat over the machine's
/// shared `/api/ws` socket ([HermesChat]), everything else through [_rest]
/// (the same contract calls, answered inside the app by the Hermes
/// handlers).
///
/// - A message is `prompt.submit` (its outbox key is the `submission_id`,
///   so a retry is not sent twice) and its reply streams from the session's
///   events. Photos go first with `image.attach_bytes`.
/// - A message that is one of Hermes's own slash commands runs it
///   (`slash.exec`): its output is the reply.
/// - Stop is `prompt.cancel`, steer is `session.steer`.
/// - "Run as task" is a message too; its progress is the same events, under
///   the run stream's names.
/// - `events()` says when the inbox or the bots' sessions changed on
///   Hermes, so the sync engine reads them again.
class HermesChatGateway implements CompanionGateway {
  HermesChatGateway(this._ctx, this._rest);

  final HermesContext _ctx;
  final CompanionGateway _rest;

  HermesChat get _chat => HermesChat.of(_ctx);

  // ---------------------------------------------------------------------------
  // Through the handlers

  @override
  Future<List<BotDto>> listBots() => _rest.listBots();

  @override
  Future<List<SessionDto>> listSessions(String botId) =>
      _rest.listSessions(botId);

  @override
  Future<SessionDto> createSession(String botId) => _rest.createSession(botId);

  @override
  Future<CapabilitiesDto> getCapabilities() => _rest.getCapabilities();

  @override
  Future<List<InboxItemDto>> getPendingInbox() => _rest.getPendingInbox();

  @override
  Future<List<BotMessageDto>> listMessages({int after = 0}) =>
      _rest.listMessages(after: after);

  @override
  Future<String> openBotChat(String botId) => _rest.openBotChat(botId);

  @override
  Future<List<TranscriptRow>> listSessionTranscript(
    String botId,
    String sessionId, {
    int limit = 100,
  }) => _rest.listSessionTranscript(botId, sessionId, limit: limit);

  @override
  Future<String> uploadFile(
    String botId, {
    required String name,
    required List<int> bytes,
  }) => _rest.uploadFile(botId, name: name, bytes: bytes);

  @override
  Future<InboxItemDto> resolve(String itemId, Map<String, Object?> body) =>
      _rest.resolve(itemId, body);

  @override
  Future<String?> retryInboxItem(String itemId) => _rest.retryInboxItem(itemId);

  @override
  Future<SessionDto> updateSession(
    String botId,
    String sessionId, {
    String? title,
    bool? pinned,
    bool? archived,
  }) => _rest.updateSession(
    botId,
    sessionId,
    title: title,
    pinned: pinned,
    archived: archived,
  );

  @override
  Future<void> deleteSession(String botId, String sessionId) =>
      _rest.deleteSession(botId, sessionId);

  @override
  Future<List<SessionDto>> listArchivedSessions(String botId) =>
      _rest.listArchivedSessions(botId);

  // ---------------------------------------------------------------------------
  // Chat

  @override
  Future<ChatTurn> sendChatMessage({
    required String botId,
    required String sessionId,
    required String content,
    required String idempotencyKey,
    List<String> images = const [],
  }) => _guard(() async {
    if (images.isEmpty && await _isHermesCommand(botId, sessionId, content)) {
      final slash = await _slash(botId, sessionId, content, idempotencyKey);
      if (slash != null) return slash;
    }
    final attachments = [
      for (final url in images) await _chat.attachImage(botId, sessionId, url),
    ];
    final sent = await _chat.send(
      bot: botId,
      sid: sessionId,
      text: content,
      submissionId: idempotencyKey,
      attachments: attachments,
    );
    return ChatTurn(
      runKey: turnKey(sessionId, sent.admissionId),
      events: chatEventsOf(sent.events)
          .handleError((Object e, StackTrace st) => throw _remote(e)),
    );
  });

  /// Whether [text] starts with a command Hermes runs itself (its
  /// `commands.catalog`, kept 10 minutes per bot).
  Future<bool> _isHermesCommand(String bot, String sid, String text) async {
    final t = text.trimLeft();
    if (!t.startsWith('/') || t.length < 2) return false;
    final word = t.split(RegExp(r'\s')).first.toLowerCase();
    final known = await _ctx.cache.get<Set<String>>(
      'chat.commands.$bot',
      const Duration(minutes: 10),
      () async {
        final c = await _ctx.socket.callMap('commands.catalog', {
          'profile': bot,
        });
        final names = <String>{};
        if (c['canon'] case final Map<Object?, Object?> canon) {
          names.addAll(canon.keys.map((k) => '$k'.toLowerCase()));
        }
        if (c['commands'] case final Map<Object?, Object?> commands) {
          for (final MapEntry(:key, :value) in commands.entries) {
            if (value is Map && value['slash_exec'] == false) continue;
            names.add('$key'.toLowerCase());
          }
        }
        if (c['skills'] case final Map<Object?, Object?> skills) {
          names.addAll(skills.keys.map((k) => '$k'.toLowerCase()));
        }
        return names;
      },
      now: _ctx.now,
    );
    return known.contains(word);
  }

  /// Runs the slash command [text] (`slash.exec`). Its output is the reply;
  /// a command that turns into a message (a skill, `/retry`) sends that.
  Future<ChatTurn?> _slash(
    String bot,
    String sid,
    String text,
    String key,
  ) async {
    await _chat.attach(bot, sid);
    final r = await _ctx.socket.callMap('slash.exec', {
      'profile': bot,
      'session_id': sid,
      'command': text.trim(),
    }, const Duration(minutes: 2));
    final message = r['message'];
    if (message is String && message.trim().isNotEmpty) {
      final sent = await _chat.send(
        bot: bot,
        sid: sid,
        text: message,
        submissionId: key,
      );
      return ChatTurn(
        runKey: turnKey(sid, sent.admissionId),
        events: chatEventsOf(sent.events)
            .handleError((Object e, StackTrace st) => throw _remote(e)),
      );
    }
    final output = r['output'];
    return ChatTurn(
      events: Stream.fromIterable([
        if (output is String && output.trim().isNotEmpty)
          ChatTextDelta(output.trim()),
        const ChatDone(),
      ]),
    );
  }

  @override
  Future<void> stopRun(String botId, String runId) => _guard(() async {
    final key = parseTurnKey(runId);
    if (key == null) throw const RejectedError('not_found', status: 404);
    try {
      await _chat.stop(botId, key.sessionId, key.admissionId);
    } on HermesRpcError catch (e) {
      // Already over: stopping it is done.
      if (_over.contains(hermesRefusal(e))) return;
      rethrow;
    }
  });

  @override
  Future<void> steerRun(String botId, String runId, String text) =>
      _guard(() async {
        final key = parseTurnKey(runId);
        if (key == null) throw const RejectedError('not_found', status: 404);
        await _chat.steer(botId, key.sessionId, text);
      });

  // ---------------------------------------------------------------------------
  // Run as task

  @override
  Future<RunDto> createRun({
    required String botId,
    required String? sessionId,
    required String input,
    required String idempotencyKey,
    List<String> images = const [],
  }) => _guard(() async {
    final sid =
        sessionId ??
        (await _chat.create(botId, title: _titleOf(input)))['session_id']!
            as String;
    final attachments = [
      for (final url in images) await _chat.attachImage(botId, sid, url),
    ];
    final sent = await _chat.send(
      bot: botId,
      sid: sid,
      text: input,
      submissionId: idempotencyKey,
      attachments: attachments,
    );
    // Its events are read again from [runEvents].
    sent.events.listen(null, onError: (Object _) {}).cancel().ignore();
    return RunDto(
      runId: turnKey(sid, sent.admissionId),
      status: 'running',
      title: _titleOf(input),
      startedAt: _ctx.now(),
    );
  });

  static String _titleOf(String input) {
    final line = input.trim().split('\n').first;
    return line.length <= 60 ? line : '${line.substring(0, 59)}…';
  }

  @override
  Future<RunDto> getRun(String botId, String runId) => _guard(() async {
    final key = parseTurnKey(runId);
    if (key == null) throw const RejectedError('not_found', status: 404);
    final Map<String, Object?> r;
    try {
      r = await _chat.receipt(botId, key.sessionId, key.admissionId);
    } on HermesRpcError catch (e) {
      if (hermesRefusal(e) == 'not_found') {
        throw const RejectedError('not_found', status: 404);
      }
      rethrow;
    }
    return RunDto(runId: runId, status: runStatusOfReceipt(r));
  });

  @override
  Stream<RunStreamEvent> runEvents(
    String botId,
    String runId, {
    int? lastEventId,
  }) async* {
    final key = parseTurnKey(runId);
    if (key == null) throw const RejectedError('not_found', status: 404);
    final Stream<HermesEvent> events;
    try {
      events = await _chat.follow(botId, key.sessionId, key.admissionId);
    } on Object catch (e) {
      throw _remote(e);
    }
    var id = lastEventId ?? 0;
    try {
      await for (final e in events) {
        final ev = runEventOf(e);
        if (ev == null) continue;
        id = e.seq != null && e.seq! > id ? e.seq! : id + 1;
        yield RunEventMessage(id, event: ev.name, data: ev.data);
      }
    } on HermesException {
      // Not followed to its end (it ended while away, or the socket did not
      // come back): its receipt says how it ended.
      final RunDto run;
      try {
        run = await getRun(botId, runId);
      } on RejectedError catch (r) {
        if (r.status == 404) {
          yield RunSnapshot(
            id + 1,
            run: RunDto(runId: runId, status: 'lost'),
          );
          return;
        }
        rethrow;
      }
      yield RunSnapshot(id + 1, run: run);
    }
  }

  // ---------------------------------------------------------------------------
  // Events

  @override
  Stream<CompanionStreamEvent> events({int? lastSeq}) {
    var seq = lastSeq ?? 0;
    late StreamController<CompanionStreamEvent> out;
    final subs = <StreamSubscription<Object?>>[];
    void add(String kind) {
      if (!out.isClosed) {
        out.add(CompanionEventMessage(seq: ++seq, kind: kind));
      }
    }

    var wasReady = _ctx.socket.state == HermesSocketState.ready;
    out = StreamController<CompanionStreamEvent>(
      onListen: () {
        subs
          ..add(
            _chat.changes.listen((kind) {
              if (kind == 'inbox.changed') {
                add('inbox.changed');
              } else {
                // A bot's sessions moved: a task's result may have come, a
                // session may wait on an answer now.
                add('message.created');
                add('inbox.changed');
              }
            }),
          )
          ..add(
            _ctx.socket.states.listen((s) {
              final ready = s == HermesSocketState.ready;
              if (ready && !wasReady) {
                // Back after a drop: what changed meanwhile was not seen.
                add('inbox.changed');
                add('message.created');
              }
              wasReady = ready;
            }),
          );
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return out.stream;
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on RemoteError {
      rethrow;
    } on Object catch (e) {
      throw _remote(e);
    }
  }
}

/// Refusals that mean the turn is already over.
const _over = {'stale_generation', 'not_running', 'session_idle', 'terminal'};

/// A Hermes failure as the [RemoteError] the data layer understands.
RemoteError _remote(Object e) => switch (e) {
  final RemoteError r => r,
  HermesUnreachable() => const OfflineError(),
  HermesSignedOut() => const AuthError(),
  HermesTimeout(:final message) => TransientError(message),
  HermesSocketClosed(:final message) => TransientError(message),
  HermesRpcError(:final code) when code >= 5000 => TransientError(
    hermesRefusal(e),
  ),
  HermesRpcError() => RejectedError(
    hermesRefusal(e) ?? 'hermes_refused',
    status: 409,
  ),
  HermesProblem(:final status, :final code, :final detail, :final retryAfter) =>
    status == 401
        ? const AuthError()
        : (status == 429 || status == 503) && retryAfter != null
        ? BusyError(retryAfter)
        : status >= 500 && status != 501
        ? TransientError(code)
        : RejectedError(code, status: status, detail: detail),
  final HermesException h => TransientError(h.message),
  _ => remoteErrorOf(e),
};

/// The run status (§3) a `prompt.receipt` says.
String runStatusOfReceipt(Map<String, Object?> r) => switch (r['status']) {
  'queued' || 'started' => 'running',
  'terminal' => switch (r['outcome']) {
    'completed' || 'steered' => 'completed',
    'cancelled' || 'interrupted' => 'stopped',
    _ => 'failed',
  },
  _ => 'lost',
};

Map<String, Object?> _payload(HermesEvent e) => e.payload is Map
    ? (e.payload! as Map).cast<String, Object?>()
    : const <String, Object?>{};

String? _text(Object? v) => v is String && v.trim().isNotEmpty ? v : null;

String? _short(String? s, [int max = 200]) {
  if (s == null) return null;
  final t = s.trim();
  if (t.isEmpty) return null;
  return t.length <= max ? t : '${t.substring(0, max - 1)}…';
}

String? _argsOf(Object? args) =>
    args is Map && args.isNotEmpty ? jsonEncode(args) : _text(args);

String _toolName(Map<String, Object?> p) =>
    _text(p['tool_name']) ?? _text(p['name']) ?? 'tool';

String? _outputOf(Map<String, Object?> p) {
  final r = p['result_text'] ?? p['result'];
  return r is String ? r : (r == null ? null : jsonEncode(r));
}

/// One message's turn events as the chat shows them: text, tool chips,
/// glimpses of thinking, and how it ended (with each step's full
/// reasoning and each tool's call and output).
Stream<ChatStreamEvent> chatEventsOf(Stream<HermesEvent> events) async* {
  final reasoning = <String>[];
  final step = StringBuffer();
  final tools = <ToolResult>[];
  final args = <String, String?>{};
  void flush() {
    final r = step.toString().trim();
    if (r.isNotEmpty) reasoning.add(r);
    step.clear();
  }

  await for (final e in events) {
    final p = _payload(e);
    switch (e.type) {
      case 'message.delta':
        final t = p['text'];
        if (t is String && t.isNotEmpty) yield ChatTextDelta(t);
      case 'reasoning.available':
        final t = _text(p['text']);
        if (t != null) yield ChatThinking(t.trim());
      case 'reasoning.delta':
        final t = p['text'];
        if (t is String) step.write(t);
      case 'tool.start':
        flush();
        final a = _argsOf(p['args']);
        args['${p['tool_id']}'] = a;
        yield ChatToolEvent(
          started: true,
          label: _toolName(p),
          preview: _short(_text(p['context'])),
          args: a,
        );
      case 'tool.complete':
        final out = _outputOf(p);
        tools.add((
          name: _toolName(p),
          args: args['${p['tool_id']}'],
          output: _text(out),
        ));
        yield ChatToolEvent(
          started: false,
          label: _toolName(p),
          ok: p['is_error'] != true,
          preview: _short(_text(p['summary']) ?? out),
        );
      case 'message.complete':
        flush();
        final full = _text(p['reasoning']);
        if (reasoning.isEmpty && full != null) reasoning.add(full.trim());
        yield ChatDone(
          failed: p['status'] == 'error',
          stopped: p['status'] == 'interrupted',
          reasoning: reasoning,
          tools: tools,
        );
        return;
    }
  }
}

/// One turn event under the run stream's name (for "Run as task"), or null
/// for one a run does not show.
({String name, Map<String, Object?> data})? runEventOf(HermesEvent e) {
  final p = _payload(e);
  switch (e.type) {
    case 'message.delta':
      final t = p['text'];
      return t is String && t.isNotEmpty
          ? (name: 'message.delta', data: {'delta': t})
          : null;
    case 'tool.start':
      return (
        name: 'tool.started',
        data: {
          'tool': _toolName(p),
          'name': _toolName(p),
          'preview': ?_short(_text(p['context'])),
        },
      );
    case 'tool.complete':
      return (
        name: 'tool.completed',
        data: {
          'tool': _toolName(p),
          'name': _toolName(p),
          'preview': ?_short(_text(p['summary']) ?? _outputOf(p)),
          'error': p['is_error'] == true,
          'duration': ?p['duration_s'],
        },
      );
    case 'approval.request':
      return (name: 'approval.request', data: p);
    case 'clarify.request':
      return (name: 'clarify.request', data: p);
    case 'approval.settled':
      return (name: 'approval.responded', data: p);
    case 'clarify.settled':
      return (name: 'clarify.responded', data: p);
    case 'message.complete':
      return switch (p['status']) {
        'error' => (name: 'run.failed', data: p),
        'interrupted' => (name: 'run.cancelled', data: p),
        _ => (name: 'run.completed', data: {'output': p['text'] ?? ''}),
      };
  }
  return null;
}
