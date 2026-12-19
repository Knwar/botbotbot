import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'fake_hermes.dart';

/// One session of [FakeHermesChat].
class FakeSession {
  FakeSession(this.id, this.profile, {this.title, this.source = 'local'});

  final String id;
  final String profile;
  String? title;
  String source;
  bool archived = false;
  bool pinned = false;
  int revision = 1;
  int generation = 1;
  String epoch = 'r1';
  int seq = 0;
  String? model;
  String? provider;
  String? effort;

  /// The ring of sent events (frames' params), as `session.events.since`
  /// replays them.
  final ring = <Map<String, Object?>>[];

  /// Transcript rows (`role`, `content`, `timestamp`).
  final messages = <Map<String, Object?>>[];

  /// Admissions not finished: `{admission_id, input_id, status, text}`.
  final pending = <Map<String, Object?>>[];

  /// Open prompts (approval / clarify).
  final prompts = <Map<String, Object?>>[];

  /// Sockets attached (`session.resume` / `session.create` on them).
  final subscribers = <WebSocket>{};

  /// Every `prompt.submit` `attachments`.
  final attachments = <Object?>[];

  bool get running => pending.any((p) => p['status'] == 'started');
  String? get started =>
      pending
              .where((p) => p['status'] == 'started')
              .firstOrNull?['admission_id']
          as String?;
}

/// The chat side of a fake Hermes 1.0.3 (`hermes-gateway-v1`): sessions,
/// admissions, their events with `seq`/`replay_epoch`/`admission_id`, the
/// replay ring, prompts, and the dashboard's session REST calls. Install
/// it on a [FakeHermes] with [FakeHermesChat.new].
///
/// A message's turn does not run by itself: the test drives it with
/// [start], [say], [tool], [ask] and [finish] (or sets [autoReply]).
class FakeHermesChat {
  FakeHermesChat(this.hermes) {
    hermes.methods.addAll({
      'session.create': _create,
      'session.resume': _resume,
      'session.events.since': _since,
      'session.active_list': _activeList,
      'prompt.submit': _submit,
      'prompt.cancel': _cancel,
      'prompt.receipt': _receipt,
      'session.steer': _steer,
      'approval.respond': _respond,
      'clarify.respond': _respond,
      'image.attach_bytes': _attachImage,
      'commands.catalog': (_) => {
        'canon': {'/help': '/help', '/usage': '/usage'},
        'commands': {
          '/help': {'slash_exec': true},
          '/usage': {'slash_exec': true},
        },
        'skills': {'/plan': <String, Object?>{}},
      },
      'slash.exec': _slash,
      'inbox.list': _inbox,
      'session.mutate': _mutate,
    });
    hermes.httpRoutes.add(_http);
  }

  final FakeHermes hermes;
  final sessions = <String, FakeSession>{};
  int _serial = 0;

  /// When set, a submitted message is answered at once with this text.
  String? autoReply;

  /// Every `slash.exec` command.
  final slashCommands = <String>[];

  /// Every steer text.
  final steers = <String>[];

  /// Inbox items per profile (`inbox.list`).
  final inboxItems = <String, List<Map<String, Object?>>>{};

  /// Files `/api/files/download` serves, by path.
  final files = <String, List<int>>{};

  /// What `/api/chat/file-upload` got.
  final uploads = <String>[];

  /// Make a session (as another device would).
  FakeSession add(String profile, {String? title, String source = 'local'}) {
    final id = 'local-${++_serial}';
    return sessions[id] = FakeSession(
      id,
      profile,
      title: title,
      source: source,
    );
  }

  FakeSession _find(Map<String, Object?> p) {
    final s = sessions[p['session_id']];
    if (s == null) {
      throw const FakeRpcError(4001, 'not_found', {'reason': 'not_found'});
    }
    return s;
  }

  void _requireSubscribed(FakeSession s) {
    final ws = hermes.callingSocket;
    if (ws != null && !s.subscribers.contains(ws)) {
      throw const FakeRpcError(4001, 'permission_denied', {
        'reason': 'permission_denied',
      });
    }
  }

  Map<String, Object?> _snapshot(FakeSession s, {bool messages = true}) => {
    'session_id': s.id,
    'stored_session_id': s.id,
    if (messages) 'messages': s.messages,
    'message_count': s.messages.length,
    'running': s.running,
    'authority_epoch': 1,
    'replay_epoch': s.epoch,
    'last_sequence': s.seq,
    'subscription_id': 'sub-${s.id}',
    'revision': s.revision,
    'execution_generation': s.generation,
    'pending': [
      for (final p in s.pending)
        {
          'admission_id': p['admission_id'],
          'input_id': p['input_id'],
          'status': p['status'],
          'controls': ['steer', 'replace'],
        },
    ],
    'queue_held': false,
    'prompts': s.prompts,
    'info': {
      'model': s.model ?? 'fake-model',
      'provider': s.provider ?? 'custom',
      'reasoning_effort': s.effort,
      'title': s.title,
      'source': s.source,
    },
  };

  Object? _create(Map<String, Object?> p) {
    final profile = (p['profile'] as String?) ?? 'default';
    final title = p['title'] as String?;
    if (title != null) {
      final same = sessions.values
          .where((s) => s.profile == profile && s.title == title)
          .firstOrNull;
      if (same != null) {
        same.subscribers.add(hermes.callingSocket!);
        return _snapshot(same);
      }
    }
    final s = add(profile, title: title);
    s.subscribers.add(hermes.callingSocket!);
    return _snapshot(s);
  }

  Object? _resume(Map<String, Object?> p) {
    FakeSession s;
    if (p['title'] case final String title) {
      final profile = (p['profile'] as String?) ?? 'default';
      final found = sessions.values
          .where((x) => x.profile == profile && x.title == title)
          .firstOrNull;
      if (found == null) {
        throw const FakeRpcError(4001, 'not_found', {'reason': 'not_found'});
      }
      s = found;
    } else {
      s = _find(p);
    }
    s.subscribers.add(hermes.callingSocket!);
    return _snapshot(s, messages: p['omit_messages'] != true);
  }

  Object? _since(Map<String, Object?> p) {
    final s = _find(p);
    final last = (p['last_sequence'] as int?) ?? 0;
    if (p['replay_epoch'] != s.epoch) {
      return {
        'events': <Object?>[],
        'latest_seq': s.seq,
        'last_sequence': s.seq,
        'epoch': s.epoch,
        'replay_epoch': s.epoch,
        'truncated': false,
        'snapshot_required': true,
        'count': 0,
      };
    }
    final events = [
      for (final e in s.ring)
        if ((e['seq']! as int) > last) e,
    ];
    return {
      'events': events,
      'latest_seq': s.seq,
      'last_sequence': s.seq,
      'epoch': s.epoch,
      'replay_epoch': s.epoch,
      'truncated':
          s.ring.isNotEmpty && (s.ring.first['seq']! as int) > last + 1,
      'snapshot_required': false,
      'count': events.length,
    };
  }

  Object? _activeList(Map<String, Object?> p) {
    final profile = (p['profile'] as String?) ?? 'default';
    return {
      'sessions': [
        for (final s in sessions.values)
          if (s.profile == profile && (s.running || s.prompts.isNotEmpty))
            {
              'id': s.id,
              'status': s.prompts.isNotEmpty ? 'waiting' : 'working',
              'title': s.title,
              'source': s.source,
            },
      ],
    };
  }

  Object? _submit(Map<String, Object?> p) {
    final s = _find(p);
    _requireSubscribed(s);
    final input = p['submission_id'];
    if (s.pending.any((x) => x['input_id'] == input) ||
        s.messages.any((m) => m['input_id'] == input)) {
      throw const FakeRpcError(4001, 'admission_conflict', {
        'reason': 'admission_conflict',
        'field': 'request_id',
      });
    }
    if (p['attachments'] != null) s.attachments.add(p['attachments']);
    final adm = 'adm-${++_serial}';
    final busy = s.running;
    s.pending.add({
      'admission_id': adm,
      'input_id': input,
      'status': busy ? 'queued' : 'started',
      'text': p['text'],
    });
    s.messages.add({
      'role': 'user',
      'content': p['text'],
      'timestamp': _now(),
      'input_id': input,
    });
    if (!busy) {
      scheduleMicrotask(() {
        start(s.id, adm);
        if (autoReply case final reply?) {
          say(s.id, reply);
          finish(s.id);
        }
      });
    }
    return {
      'admission_id': adm,
      'ref': adm,
      'sequence': s.seq,
      'status': busy ? 'queued' : 'started',
      'outcome': null,
      'authority_epoch': 1,
      'execution_generation': s.generation,
    };
  }

  double _now() => hermes.now().millisecondsSinceEpoch / 1000;

  Object? _cancel(Map<String, Object?> p) {
    final s = _find(p);
    _requireSubscribed(s);
    final adm = p['admission_id'];
    final row = s.pending.where((x) => x['admission_id'] == adm).firstOrNull;
    if (row == null) {
      throw const FakeRpcError(4001, 'stale_generation', {
        'reason': 'stale_generation',
      });
    }
    if (row['status'] == 'queued') {
      s.pending.remove(row);
    } else {
      scheduleMicrotask(() => finish(s.id, status: 'interrupted'));
    }
    return {'status': 'cancelled', 'admission_id': adm};
  }

  final _receipts = <String, Map<String, Object?>>{};

  Object? _receipt(Map<String, Object?> p) {
    final s = _find(p);
    final adm = p['admission_id'];
    final row = s.pending.where((x) => x['admission_id'] == adm).firstOrNull;
    if (row != null) {
      return {'admission_id': adm, 'status': row['status'], 'outcome': null};
    }
    final done = _receipts[adm];
    if (done != null) return done;
    throw const FakeRpcError(4001, 'not_found', {'reason': 'not_found'});
  }

  Object? _steer(Map<String, Object?> p) {
    final s = _find(p);
    _requireSubscribed(s);
    if (!s.running) return {'status': 'rejected', 'text': p['text']};
    steers.add('${p['text']}');
    return {
      'status': 'queued',
      'text': p['text'],
      'execution_generation': s.generation,
      'authority_epoch': 1,
    };
  }

  Object? _respond(Map<String, Object?> p) {
    final s = _find(p);
    _requireSubscribed(s);
    final prompt = s.prompts
        .where((x) => x['prompt_id'] == p['prompt_id'])
        .firstOrNull;
    if (prompt == null) {
      if (p['execution_generation'] != s.generation || !s.running) {
        throw const FakeRpcError(4001, 'stale_generation', {
          'reason': 'stale_generation',
        });
      }
      return {'status': 'already_resolved', 'prompt_id': p['prompt_id']};
    }
    s.prompts.remove(prompt);
    answers.add({...p});
    scheduleMicrotask(
      () => _event(
        s,
        prompt['kind'] == 'clarify' ? 'clarify.settled' : 'approval.settled',
        {
          'prompt_id': prompt['prompt_id'],
          'execution_generation': s.generation,
        },
      ),
    );
    return {'status': 'resolved', 'prompt_id': p['prompt_id']};
  }

  /// Every approval / clarify answer.
  final answers = <Map<String, Object?>>[];

  Object? _attachImage(Map<String, Object?> p) {
    final s = _find(p);
    _requireSubscribed(s);
    final data = '${p['content_base64']}';
    if (!data.startsWith('data:image/')) {
      throw const FakeRpcError(4015, 'content_base64 required');
    }
    final path = '/opt/data/cache/images/upload-${++_serial}.png';
    return {
      'attached': true,
      'path': path,
      'mime': 'image/png',
      'name': path.split('/').last,
      'count': 1,
    };
  }

  Object? _slash(Map<String, Object?> p) {
    _find(p);
    final cmd = '${p['command']}';
    slashCommands.add(cmd);
    if (cmd.startsWith('/plan')) {
      return {'type': 'skill', 'message': 'Use the plan skill: make a plan'};
    }
    return {'type': 'exec', 'output': 'Output of $cmd'};
  }

  Object? _inbox(Map<String, Object?> p) {
    final items = inboxItems[p['profile'] ?? 'default'] ?? const [];
    return {'items': items, 'unread_count': items.length};
  }

  Object? _mutate(Map<String, Object?> p) {
    final s = _find(p);
    if (p['expected_revision'] != s.revision) {
      throw const FakeRpcError(4001, 'revision_conflict', {
        'reason': 'revision_conflict',
      });
    }
    final payload = (p['payload']! as Map).cast<String, Object?>();
    switch (p['operation']) {
      case 'model':
        if (payload['model'] == 'reset') {
          s.model = null;
          s.provider = null;
        } else {
          s.model = payload['model'] as String?;
          s.provider = payload['provider'] as String? ?? s.provider;
        }
      case 'reasoning':
        s.effort = payload['effort'] as String?;
    }
    s.revision++;
    return {'ok': true, 'revision': s.revision, 'operation': p['operation']};
  }

  // --- driving a turn ------------------------------------------------------

  /// Sends a session event to its subscribers and keeps it in the ring.
  void _event(FakeSession s, String type, Map<String, Object?> payload) {
    final frame = <String, Object?>{
      'type': type,
      'session_id': s.id,
      'payload': payload,
      'seq': ++s.seq,
      'replay_epoch': s.epoch,
      'authority_epoch': 1,
      'execution_generation': s.generation,
      'admission_id': ?s.started,
    };
    s.ring.add(frame);
    if (s.ring.length > ringSize) s.ring.removeAt(0);
    hermes.emit(
      type,
      sessionId: s.id,
      payload: payload,
      params: {
        for (final e in frame.entries)
          if (e.key != 'type' && e.key != 'session_id' && e.key != 'payload')
            e.key: e.value,
      },
      to: s.subscribers,
    );
  }

  /// How many events a session keeps for catch-up.
  int ringSize = 512;

  /// Starts the next queued message of [sid] (or [admission]).
  void start(String sid, [String? admission]) {
    final s = sessions[sid]!;
    final row = admission == null
        ? s.pending.firstWhere((p) => p['status'] == 'queued')
        : s.pending.firstWhere((p) => p['admission_id'] == admission);
    row['status'] = 'started';
    s.generation++;
    _event(s, 'message.start', {'turn_id': 't${s.generation}'});
  }

  final _replies = <String, StringBuffer>{};

  void say(String sid, String text) {
    final s = sessions[sid]!;
    (_replies[sid] ??= StringBuffer()).write(text);
    _event(s, 'message.delta', {'text': text, 'turn_id': 't${s.generation}'});
  }

  void thinking(String sid, String text) {
    final s = sessions[sid]!;
    _event(s, 'reasoning.available', {'text': text});
    _event(s, 'reasoning.delta', {'text': text});
  }

  void tool(
    String sid,
    String name, {
    String? context,
    Map<String, Object?>? args,
    String? result,
    bool error = false,
  }) {
    final s = sessions[sid]!;
    final id = 'tool-${++_serial}';
    _event(s, 'tool.start', {
      'tool_id': id,
      'name': name,
      'tool_name': name,
      'context': ?context,
      'args': ?args,
    });
    _event(s, 'tool.complete', {
      'tool_id': id,
      'name': name,
      'is_error': error,
      'result': ?result,
    });
  }

  /// Asks for an approval of [command]; returns its prompt id.
  String ask(String sid, String command, {String kind = 'approval'}) {
    final s = sessions[sid]!;
    final id = 'p-${++_serial}';
    final prompt = <String, Object?>{
      'kind': kind,
      'prompt_id': id,
      'execution_generation': s.generation,
      if (kind == 'approval') ...{
        'command': command,
        'description': 'run a command',
        'choices': ['once', 'deny', 'session', 'always'],
      } else ...{
        'question': command,
        'choices': ['yes', 'no'],
        'multi_select': false,
      },
      'timeout_s': 900,
    };
    s.prompts.add(prompt);
    _event(
      s,
      kind == 'clarify' ? 'clarify.request' : 'approval.request',
      prompt,
    );
    return id;
  }

  /// Ends the running turn of [sid]; the next queued message starts.
  void finish(String sid, {String status = 'complete'}) {
    final s = sessions[sid]!;
    final adm = s.started;
    final text = _replies.remove(sid)?.toString() ?? '';
    _event(s, 'message.complete', {
      'text': text,
      'admission_id': adm,
      'status': status,
      'outcome': status == 'interrupted' ? 'cancelled' : 'completed',
    });
    s.pending.removeWhere((p) => p['admission_id'] == adm);
    s.prompts.clear();
    if (text.isNotEmpty) {
      s.messages.add({
        'role': 'assistant',
        'content': text,
        'timestamp': _now(),
        'finish_reason': 'stop',
      });
    }
    if (adm != null) {
      _receipts[adm] = {
        'admission_id': adm,
        'status': 'terminal',
        'outcome': status == 'interrupted' ? 'cancelled' : 'completed',
      };
    }
    if (s.pending.isNotEmpty) start(s.id);
  }

  /// Hermes restarted: replay rings and subscriptions are gone.
  void restart() {
    for (final s in sessions.values) {
      s
        ..epoch = '${s.epoch}x'
        ..ring.clear()
        ..subscribers.clear();
    }
  }

  // --- REST ----------------------------------------------------------------

  Map<String, Object?> _row(FakeSession s) => {
    'id': s.id,
    'source': s.source,
    'title': s.title,
    'started_at': 1797650000.0,
    'last_activity_at': 1797650000.0 + s.seq,
    'message_count': s.messages.length,
    'archived': s.archived,
    'pinned': s.pinned,
    'runtime_revision': s.revision,
    'runtime_generation': s.generation,
    'profile_name': s.profile,
  };

  FakeReply? _http(FakeCall c) {
    final q = c.uri.queryParameters;
    final profile = q['profile'] ?? 'default';
    final parts = c.path.split('/');
    if (c.path == '/api/sessions' && c.method == 'GET') {
      final archived = q['archived'] ?? 'exclude';
      return FakeReply.json({
        'sessions': [
          for (final s in sessions.values)
            if (s.profile == profile &&
                (q['source'] == null || s.source == q['source']) &&
                (archived == 'include' || (archived == 'only') == s.archived))
              _row(s),
        ],
      });
    }
    if (c.path == '/api/profiles/sessions' && c.method == 'GET') {
      final excluded = (q['exclude_sources'] ?? '').split(',');
      return FakeReply.json({
        'sessions': [
          for (final s in sessions.values)
            if (s.profile == profile && !excluded.contains(s.source))
              {..._row(s), 'preview': 'hello from ${s.source}'},
        ],
        'total': sessions.values.length,
      });
    }
    if (parts.length >= 4 && parts[1] == 'api' && parts[2] == 'sessions') {
      final s = sessions[Uri.decodeComponent(parts[3])];
      if (s == null) return FakeReply.json({'detail': 'nope'}, status: 404);
      if (parts.length == 5 && parts[4] == 'messages') {
        return FakeReply.json({'session_id': s.id, 'messages': s.messages});
      }
      switch (c.method) {
        case 'GET':
          return FakeReply.json(_row(s));
        case 'PATCH':
          final b = (c.json! as Map).cast<String, Object?>();
          if (b['request_id'] == null || b['expected_revision'] != s.revision) {
            return FakeReply.json({
              'detail': 'mutation_identity_required',
            }, status: 409);
          }
          if (b['title'] is String) s.title = b['title'] as String;
          if (b['pinned'] is bool) s.pinned = b['pinned']! as bool;
          if (b['archived'] is bool) s.archived = b['archived']! as bool;
          s.revision++;
          return FakeReply.json({'session': _row(s)});
        case 'DELETE':
          if (q['request_id'] == null ||
              q['expected_revision'] != '${s.revision}') {
            return FakeReply.json({
              'detail': 'mutation_identity_required',
            }, status: 409);
          }
          if (s.running) {
            return FakeReply.json({'detail': 'session_busy'}, status: 409);
          }
          sessions.remove(s.id);
          return FakeReply.json({'ok': true});
      }
    }
    if (c.path == '/api/model/options') {
      return FakeReply.json({
        'providers': [
          {
            'slug': 'custom',
            'capabilities': {
              'fake-model': {
                'reasoning': true,
                'reasoning_efforts': ['low', 'high'],
              },
              'plain-model': {'reasoning': false},
            },
          },
        ],
      });
    }
    if (c.path == '/api/files/download') {
      final bytes = files[q['path']];
      if (bytes == null) return FakeReply.json({'detail': 'no'}, status: 404);
      return FakeReply(
        200,
        body: utf8.decode(bytes),
        headers: {
          'content-length': ['${bytes.length}'],
        },
      );
    }
    if (c.path == '/api/chat/file-upload' && c.method == 'POST') {
      uploads.add(c.body);
      return FakeReply.json({
        'path': '/opt/data/uploads/up-${++_serial}.txt',
        'size': 5,
      });
    }
    if (c.path == '/api/audio/voice-config') {
      return FakeReply.json({
        'stt': {'mode': 'direct'},
        'tts': {'mode': 'relay', 'reason': 'no credentials'},
      });
    }
    if (c.path == '/api/audio/transcribe') {
      return FakeReply.json({'transcript': ' hello there '});
    }
    if (c.path == '/api/audio/speak') {
      return FakeReply.json({
        'data_url': 'data:audio/mpeg;base64,AAAA',
        'mime_type': 'audio/mpeg',
      });
    }
    return null;
  }
}
