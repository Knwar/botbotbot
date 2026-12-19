import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';

import 'fake_hermes.dart';

const _connector = '/api/plugins/hermes-mobile-app-connector';

final _rnd = Random(7);

String _hex(int bytes) => [
  for (var i = 0; i < bytes; i++)
    _rnd.nextInt(256).toRadixString(16).padLeft(2, '0'),
].join();

String _key() => base64Url
    .encode([for (var i = 0; i < 32; i++) _rnd.nextInt(256)])
    .replaceAll('=', '');

/// Hermes's mobile connector (2.0.3) on a [FakeHermes]: `GET …/setup` and
/// `GET|POST …/pair?profile=`. A bot keeps its install key across pairings,
/// as the connector does.
class FakeConnector {
  FakeConnector(this.hermes) {
    hermes.routes.add(_route);
  }

  final FakeHermes hermes;

  /// False: the plugin is not installed (404).
  bool installed = true;
  String state = 'ready';
  List<String> bots = ['default'];

  /// Bot → `{install_key, preview_key, relay_url}`.
  final pairings = <String, Map<String, String>>{};

  /// `METHOD profile` of every pairing call.
  final calls = <String>[];

  /// Pairs [bot] the way another app would, with another relay.
  void pairElsewhere(String bot, String relay) => pairings[bot] = {
    'install_key': _key(),
    'preview_key': base64.encode([for (var i = 0; i < 32; i++) i]),
    'relay_url': relay,
  };

  static String installIdOf(String key) =>
      crypto.sha256.convert(utf8.encode(key)).toString();

  FakeReply? _route(FakeCall c) {
    if (!c.path.startsWith(_connector)) return null;
    if (!installed) return FakeReply.json({'detail': 'Not Found'}, status: 404);
    final bot = c.uri.queryParameters['profile'] ?? 'default';
    switch ((c.method, c.path.substring(_connector.length))) {
      case ('GET', '/setup'):
        return FakeReply.json({
          'protocol_version': 2,
          'plugin_version': '2.0.3',
          'state': state,
          'profiles': bots,
        });
      case ('GET', '/pair'):
        calls.add('GET $bot');
        final p = pairings[bot];
        return FakeReply.json({
          'paired': p != null,
          'install_id': p == null ? null : installIdOf(p['install_key']!),
          'relay_url': p?['relay_url'],
          'source': 'plugin',
          'notifications_ready': p != null,
        });
      case ('POST', '/pair'):
        calls.add('POST $bot');
        final body = (c.json as Map?) ?? const {};
        final p = pairings[bot] ??= {
          'install_key': _key(),
          'preview_key': base64.encode([
            for (var i = 0; i < 32; i++) _rnd.nextInt(256),
          ]),
          'relay_url': '',
        };
        p['relay_url'] = '${body['relay_url'] ?? ''}';
        return FakeReply.json({
          'paired': true,
          'install_key': p['install_key'],
          'install_id': installIdOf(p['install_key']!),
          'preview_key': p['preview_key'],
          'relay_url': p['relay_url'],
        });
      case ('DELETE', '/pair'):
        calls.add('DELETE $bot');
        pairings.remove(bot);
        return FakeReply.json({'paired': false});
    }
    return FakeReply.json({'detail': 'Not Found'}, status: 404);
  }
}

/// The push relay as the phone reaches it, as a dio transport: `/register`,
/// `/unregister` and `/notify`, each recorded.
class FakeRelay implements HttpClientAdapter {
  /// install key → endpoints.
  final endpoints = <String, Set<String>>{};
  final calls = <({String path, Map<String, Object?> body, String? auth})>[];

  /// The status `/notify` answers with.
  int notifyStatus = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    final body = bytes.isEmpty
        ? <String, Object?>{}
        : (jsonDecode(utf8.decode(bytes)) as Map).cast<String, Object?>();
    calls.add((
      path: options.uri.path,
      body: body,
      auth: options.headers['authorization'] as String?,
    ));
    final key = '${body['install_key']}';
    Object? reply;
    var status = 200;
    switch (options.uri.path) {
      case '/register':
        (endpoints[key] ??= {}).add('${body['endpoint']}');
        reply = {
          'install_id': FakeConnector.installIdOf(key),
          'endpoints': endpoints[key]!.length,
        };
      case '/unregister':
        endpoints[key]?.remove('${body['endpoint']}');
        reply = {
          'install_id': FakeConnector.installIdOf(key),
          'endpoints': endpoints[key]?.length ?? 0,
        };
      case '/notify':
        status = notifyStatus;
        reply = {'status': 'sent', 'sent': 1, 'failed': 0};
      default:
        status = 404;
        reply = {'error': 'not_found'};
    }
    return ResponseBody.fromString(
      jsonEncode(reply),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Hermes's cron through the dashboard (`/api/cron/jobs…`), the sessions a
/// run leaves (`/api/sessions/{id}/messages`, `/api/sessions?source=`), and
/// `profiles.configure` for `ui_meta`.
class FakeCron {
  FakeCron(this.hermes) {
    hermes.routes.add(_route);
    hermes.methods['profiles.configure'] = (p) {
      final name = p['name'];
      final profile = hermes.profiles.firstWhere(
        (x) => x['name'] == name,
        orElse: () => throw const FakeRpcError(4064, 'profile not found'),
      );
      final meta = {...?(profile['ui_meta'] as Map?)?.cast<String, Object?>()};
      meta.addAll((p['ui_meta']! as Map).cast<String, Object?>());
      profile['ui_meta'] = meta;
      return {'ok': true};
    };
  }

  final FakeHermes hermes;

  /// Job id → job (with `profile`).
  final jobs = <String, Map<String, Object?>>{};

  /// Job id → its runs, oldest first.
  final runs = <String, List<Map<String, Object?>>>{};

  /// Session id → its messages.
  final messages = <String, List<Map<String, Object?>>>{};

  /// Bot → its webhook sessions.
  final webhookSessions = <String, List<Map<String, Object?>>>{};

  /// What a triggered run answers.
  String answer = 'All quiet on the feeds.';

  /// A trigger that never answers within the app's wait.
  bool slowTrigger = false;

  /// `METHOD path` with the body, of every cron call that changes something.
  final changes = <String>[];

  double _epoch(DateTime t) => t.millisecondsSinceEpoch / 1000;

  /// A job as the dashboard keeps it.
  Map<String, Object?> addJob(
    String bot, {
    String? id,
    String name = 'Morning digest',
    String prompt = 'Read my feeds.',
    String deliver = 'local',
    bool enabled = true,
    DateTime? nextRunAt,
    DateTime? lastRunAt,
    Map<String, Object?>? live,
  }) {
    final jid = id ?? _hex(6);
    return jobs[jid] = {
      'id': jid,
      'name': name,
      'prompt': prompt,
      'schedule': {
        'kind': 'interval',
        'minutes': 1440,
        'display': 'every 1440m',
      },
      'schedule_display': 'every 1440m',
      'repeat': {'times': null, 'completed': 0},
      'enabled': enabled,
      'state': enabled ? 'scheduled' : 'paused',
      'deliver': deliver,
      'next_run_at': (nextRunAt ?? hermes.now().add(const Duration(hours: 3)))
          .toUtc()
          .toIso8601String(),
      'last_run_at': lastRunAt?.toUtc().toIso8601String(),
      'live_execution': live,
      'latest_execution': null,
      'profile': bot,
      'is_default_profile': bot == 'default',
    };
  }

  /// A finished run of [jid] that answered [text].
  Map<String, Object?> addRun(
    String jid, {
    required String text,
    DateTime? at,
    String outcome = 'ok',
    bool ended = true,
  }) {
    final started = at ?? hermes.now().subtract(const Duration(minutes: 5));
    final sid = 'cron_${jid}_${runs[jid]?.length ?? 0}';
    final run = {
      'id': sid,
      'cron_job_id': jid,
      'started_at': _epoch(started),
      'ended_at': ended
          ? _epoch(started.add(const Duration(seconds: 42)))
          : null,
      'end_reason': ended ? 'cron_complete' : null,
      'is_active': !ended,
      'execution_outcome': {'status': outcome},
    };
    (runs[jid] ??= []).add(run);
    messages[sid] = [
      {'role': 'user', 'content': 'the prompt'},
      {'role': 'assistant', 'content': text},
    ];
    final job = jobs[jid];
    if (job != null && ended) {
      job['last_run_at'] = started.toUtc().toIso8601String();
      job['latest_execution'] = {'status': outcome, 'error': null};
      final r = job['repeat']! as Map;
      r['completed'] = (r['completed']! as int) + 1;
    }
    return run;
  }

  static final _jobPath = RegExp(r'^/api/cron/jobs/([^/]+)(/[a-z]+)?$');
  static final _messagesPath = RegExp(r'^/api/sessions/([^/]+)/messages$');

  FakeReply _job(Map<String, Object?> j) => FakeReply.json(j);

  FakeReply? _route(FakeCall c) {
    final q = c.uri.queryParameters;
    final bot = q['profile'] ?? 'default';
    if (c.path == '/api/cron/jobs') {
      if (c.method == 'GET') {
        return FakeReply.json([
          for (final j in jobs.values)
            if (bot == 'all' || j['profile'] == bot) j,
        ]);
      }
      if (c.method == 'POST') {
        final b = (c.json! as Map).cast<String, Object?>();
        changes.add('POST $bot ${jsonEncode(b)}');
        final j = addJob(
          bot,
          name: b['name']! as String,
          prompt: b['prompt']! as String,
          deliver: b['deliver'] as String? ?? 'local',
        );
        return _job(j);
      }
    }
    if (c.path == '/api/sessions' && c.method == 'GET') {
      return FakeReply.json({
        'sessions': [if (q['source'] == 'webhook') ...?webhookSessions[bot]],
      });
    }
    if (_messagesPath.firstMatch(c.path) case final m?) {
      final sid = Uri.decodeComponent(m[1]!);
      return FakeReply.json({
        'session_id': sid,
        'profile': bot,
        'messages': messages[sid] ?? const [],
      });
    }
    final m = _jobPath.firstMatch(c.path);
    if (m == null) return null;
    final jid = m[1]!;
    final verb = m[2];
    final job = jobs[jid];
    if (job == null || job['profile'] != bot) {
      return FakeReply.json({'detail': 'Job not found'}, status: 404);
    }
    switch ((c.method, verb)) {
      case ('GET', null):
        return _job(job);
      case ('PUT', null):
        changes.add('PUT $jid ${c.body}');
        final updates = ((c.json! as Map)['updates']! as Map)
            .cast<String, Object?>();
        job.addAll(updates);
        return _job(job);
      case ('DELETE', null):
        changes.add('DELETE $jid');
        jobs.remove(jid);
        return FakeReply.json({'ok': true});
      case ('POST', '/pause'):
        changes.add('pause $jid');
        job['enabled'] = false;
        job['state'] = 'paused';
        return _job(job);
      case ('POST', '/resume'):
        changes.add('resume $jid');
        job['enabled'] = true;
        job['state'] = 'scheduled';
        return _job(job);
      case ('POST', '/trigger'):
        changes.add('trigger $jid');
        addRun(jid, text: answer, at: hermes.now());
        return _job(job);
      case ('POST', '/cancel'):
        changes.add('cancel $jid');
        final live = job['live_execution'] != null;
        job['live_execution'] = null;
        return FakeReply.json({'cancelled': live});
      case ('GET', '/runs'):
        final limit = int.tryParse(q['limit'] ?? '') ?? 20;
        return FakeReply.json({
          'runs': [...?runs[jid]?.reversed].take(limit).toList(),
        });
    }
    return null;
  }
}

/// Hermes's hosted rooms over the socket's `groups.*`: rooms, their logs,
/// and `groups.changed` when one moves. [reply] answers a message for each
/// member (null: the member passes).
class FakeGroups {
  FakeGroups(this.hermes) {
    hermes.methods.addAll({
      'groups.list': (p) => {
        'rooms': [
          for (final r in rooms.values)
            {...r, 'latest_seq': logs[r['room_id']]!.length},
        ],
      },
      'groups.log': (p) {
        final log = _log(p['room_id']);
        final since = (p['since_seq'] as num?)?.toInt() ?? 0;
        final limit = (p['limit'] as num?)?.toInt() ?? 100;
        final events = [
          for (final e in log)
            if ((e['seq']! as int) > since) e,
        ];
        return {
          'events': events.take(limit).toList(),
          'latest_seq': log.length,
          'has_more': events.length > limit,
        };
      },
      'groups.create': (p) {
        final id = p['room_id']! as String;
        final room = {
          'room_id': id,
          'name': p['name'],
          'members': p['members'],
          'created_at': hermes.now().millisecondsSinceEpoch / 1000,
        };
        rooms[id] = room;
        logs[id] = [];
        created.add(p);
        return {'room': room};
      },
      'groups.send': (p) {
        final id = p['room_id'];
        final payload = (p['payload'] as Map?)?.cast<String, Object?>() ?? {};
        if (payload['thread_id'] is! String) {
          throw const FakeRpcError(4001, 'invalid_params');
        }
        final event = _add(
          id,
          'message.user',
          {'kind': 'user', 'id': 'desktop'},
          {'text': payload['text'], 'thread_id': payload['thread_id']},
        );
        for (final member
            in (rooms[id]!['members']! as List).cast<Map<String, Object?>>()) {
          final profile = member['profile'] as String;
          final said = reply(profile, '${payload['text']}');
          _add(
            id,
            'turn.started',
            {'kind': 'gateway'},
            {'member_id': member['member_id']},
          );
          if (said == null) {
            _add(
              id,
              'turn.failed',
              {'kind': 'gateway'},
              {'member_id': member['member_id'], 'error': 'runtime_draining'},
            );
            continue;
          }
          _add(
            id,
            'message.member',
            {'kind': 'member', 'id': member['member_id'], 'profile': profile},
            {'member_id': member['member_id'], 'text': said},
          );
          _add(
            id,
            'turn.settled',
            {'kind': 'gateway'},
            {'member_id': member['member_id']},
          );
        }
        scheduleMicrotask(
          () => hermes.emit(
            'groups.changed',
            payload: {
              'room_ids': [id],
            },
          ),
        );
        return {'event': event};
      },
      'groups.disband': (p) {
        _log(p['room_id']);
        rooms.remove(p['room_id']);
        logs.remove(p['room_id']);
        return {'ok': true};
      },
    });
  }

  final FakeHermes hermes;
  final rooms = <String, Map<String, Object?>>{};
  final logs = <String, List<Map<String, Object?>>>{};
  final created = <Map<String, Object?>>[];

  String? Function(String bot, String text) reply = (bot, text) =>
      'Hello from $bot.';

  List<Map<String, Object?>> _log(Object? id) =>
      logs[id] ?? (throw const FakeRpcError(4004, 'not_found'));

  Map<String, Object?> _add(
    Object? id,
    String kind,
    Map<String, Object?> actor,
    Map<String, Object?> payload,
  ) {
    final log = _log(id);
    final e = {
      'room_id': id,
      'seq': log.length + 1,
      'event_id': '$kind:${log.length + 1}',
      'kind': kind,
      'actor': actor,
      'payload': payload,
      'created_at': hermes.now().millisecondsSinceEpoch / 1000,
    };
    log.add(e);
    return e;
  }
}
