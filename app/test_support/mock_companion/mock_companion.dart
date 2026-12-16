import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

import 'fixtures.dart';
import 'mock_device.dart';

/// One request the mock saw.
class MockRequest {
  MockRequest(this.method, this.path, this.headers, this.body);
  final String method;
  final String path;
  final Map<String, String> headers;
  final String body;

  String? get lastEventId => headers['last-event-id'];
  String? get idempotencyKey => headers['idempotency-key'];

  @override
  String toString() => '$method $path';
}

/// An in-process stand-in for the companion (spec ADR 7), served over a real
/// loopback socket so the app's real dio, SSE client, gateway, repositories
/// and sync engine run unchanged against it.
///
/// It replays `.sse` [Fixtures] as run and chat streams. Wire shapes are the
/// provisional ones documented on `DioCompanionGateway`.
///
/// Handles: `/capabilities`, `/bots`, `/inbox`, `/messages`, `/events` (held
/// open, no events), `POST/GET /bots/{b}/hermes/v1/runs[/{id}[/events|/stop]]` and
/// `POST /bots/{b}/hermes/api/sessions/{s}/chat/stream`. A bearer token is
/// required on everything.
class MockCompanion {
  MockCompanion(this.fixtures, {this.token = 'bbb_mock'});

  final Fixtures fixtures;
  final String token;

  HttpServer? _server;
  int? _port;
  final _openStreams = <StreamController<List<int>>>[];

  /// Every request, in arrival order.
  final requests = <MockRequest>[];

  /// Chat-stream turns received, in order.
  final chatTurns = <({String sessionId, String message, String? key})>[];

  /// Runs created: id -> input.
  final runInputs = <String, String>{};
  final _runKeys = <String, String>{}; // Idempotency-Key -> run id
  final _runDone = <String>{};

  /// Inbox items as the companion sends them (camelCase JSON). Tests add to
  /// this list; resolve and retry change them.
  final inboxItems = <Map<String, Object?>>[];

  /// `GET /messages` serves these (wire shape: id, botId, text, createdAt),
  /// after the `after` query parameter.
  final botMessages = <Map<String, Object?>>[];

  /// `X-Companion-Run-Id` of each chat-stream turn, in order.
  final chatRunKeys = <String>[];

  /// The fixture a chat-stream turn replays.
  String chatFixture = 'chat_turn';

  /// The sessions `GET .../api/sessions` lists (ids).
  final sessions = <String>['s1'];

  /// Hermes jobs `GET .../api/jobs` lists (wire shape, snake_case); pause and
  /// resume set `state` and `enabled`. A `completed` job refuses resume (500).
  final jobs = <Map<String, Object?>>[];

  final _eventStreams = <StreamController<List<int>>>[];

  Response _jobs(Request req, List<String> rest) {
    if (rest.isEmpty && req.method == 'GET') {
      final all = req.url.queryParameters['include_disabled'] == 'true';
      return _json(200, {
        'jobs': [
          for (final j in jobs)
            if (all || j['state'] == 'scheduled') j,
        ],
      });
    }
    if (rest.length == 2 &&
        req.method == 'POST' &&
        (rest[1] == 'pause' || rest[1] == 'resume')) {
      final i = jobs.indexWhere((j) => j['id'] == rest[0]);
      if (i < 0) return _json(404, {'error': 'Job not found'});
      if (rest[1] == 'resume' && jobs[i]['state'] == 'completed') {
        return _json(500, {'error': 'Cannot activate terminal cron job'});
      }
      final paused = rest[1] == 'pause';
      jobs[i] = {
        ...jobs[i],
        'state': paused ? 'paused' : 'scheduled',
        'enabled': !paused,
      };
      return _json(200, {'job': jobs[i]});
    }
    return _json(404, {'code': 'not_found'});
  }

  /// The `runId` that `POST /inbox/{id}/retry` answers with.
  String? retryRunId = 'r_retry';

  /// Capabilities `features.chatTransport`.
  String chatTransport = 'chat_stream';

  /// Capabilities `minAppVersion`, and `features.runs` / `approvals` /
  /// `clarify`.
  String minAppVersion = '0.0.1';
  bool featureRuns = true;
  bool featureApprovals = true;
  bool featureClarify = true;

  /// The pairing code `POST /pair` accepts (single use is not enforced),
  /// and codes it answers with `pairing_code_used` / `pairing_code_expired`.
  static const pairingCode = 'GOODCODE';
  static const usedCode = 'USEDCODE';
  static const expiredCode = 'OLDCODE';

  /// Devices: the one holding [token] (this phone) first, then every one
  /// paired through `POST /pair`.
  late final devices = <MockDevice>[
    MockDevice('dev0', 'Test phone', 'android', token),
  ];
  final revokedTokens = <String>{};
  final _pairedTokens = <String?>{};

  /// Bodies of accepted `POST /pair` calls.
  final pairingAttempts = <Map<String, Object?>>[];

  /// When set, the next run-event connection serves this many events and then
  /// ends (a dropped connection mid-run); cleared when used.
  int? dropRunStreamAfter;

  /// The oldest `/events` seq the mock still holds (older ones were pruned):
  /// a connection with a `Last-Event-ID` below it gets `event: reset`.
  int? eventsFloor;

  /// Events `/events` sends right after connecting: seq -> kind.
  final eventsToSend = <int, String>{};

  /// When true, run-event connections stay open after their events.
  bool holdRunStream = false;

  /// The next this many `POST v1/runs` get 429 with `Retry-After`
  /// ([busyRetryAfter] seconds): `max_concurrent_runs` reached.
  int busyRunCreates = 0;
  int busyRetryAfter = 1;

  /// Bodies of `PUT /push/registration`, and the status it answers with.
  final pushRegistrations = <Map<String, Object?>>[];
  int pushRegistrationStatus = 204;

  /// `msgId`s handed out by `POST /push/test`, and those the app acked.
  final testPushIds = <String>[];
  final pushAcks = <String>[];

  /// Action tokens pressed, in order; token -> `applied`, `already_resolved`
  /// or `expired` (unknown tokens get 404). The next [actionFailures] presses
  /// get 503.
  final actionPresses = <String>[];
  final actionOutcomes = <String, String>{};
  int actionFailures = 0;

  /// Runs stopped through `POST .../stop` (their `GET` says `stopped`).
  final stoppedRuns = <String>{};

  final _served = <String, int>{}; // run id -> highest seq sent
  final _bootSeq = <String, int>{}; // run id -> last_seq at "boot"

  /// A companion restart: every run's ring is gone, and numbering continues
  /// from the last seq it had sent. A reconnect with a `Last-Event-ID` at or
  /// below that gets `event: snapshot` instead of a replay (spec §5).
  ///
  /// [lastSeq] says how far each run had got (run id -> seq), for runs
  /// whose events this mock instance never served.
  void restartCompanion([Map<String, int>? lastSeq]) =>
      _bootSeq.addAll(lastSeq ?? _served);

  /// Whether the server is listening.
  bool get running => _server != null;

  String get baseUrl => 'http://127.0.0.1:$_port';

  /// Run-event connections, in order.
  List<MockRequest> get runStreamRequests => requests
      .where((r) => r.path.endsWith('/events') && r.path != '/events')
      .toList();

  Future<void> start() async {
    _server = await io.serve(
      _handle,
      InternetAddress.loopbackIPv4,
      _port ?? 0,
      shared: true,
    );
    _port = _server!.port;
  }

  /// Stops listening and cuts open streams: the phone is offline from here.
  /// [start] brings it back on the same port.
  Future<void> stop() async {
    final s = _server;
    _server = null;
    for (final c in _openStreams.toList()) {
      unawaited(c.close());
    }
    _openStreams.clear();
    _eventStreams.clear();
    await s?.close(force: true);
  }

  Future<void> close() => stop();

  // ---------------------------------------------------------------------------

  Future<Response> _handle(Request req) async {
    final path = '/${req.url.path}';
    final body = await req.readAsString();
    requests.add(MockRequest(req.method, path, req.headers, body));

    if (req.method == 'POST' && path == '/pair') return _pair(body);
    if (req.method == 'POST' &&
        req.url.pathSegments.length == 2 &&
        req.url.pathSegments[0] == 'actions') {
      return _action(req.url.pathSegments[1]);
    }
    final bearer = req.headers['authorization'];
    if (bearer != null && revokedTokens.contains(bearer.split(' ').last)) {
      return _json(401, {'code': 'device_revoked'});
    }
    if (bearer != 'Bearer $token' &&
        !_pairedTokens.contains(bearer?.split(' ').last)) {
      return _json(401, {'code': 'unauthorized'});
    }
    final seg = req.url.pathSegments;
    try {
      if (req.method == 'GET' && path == '/devices') {
        return _json(200, [for (final d in devices) d.toJson()]);
      }
      if (req.method == 'DELETE' && seg.length == 2 && seg[0] == 'devices') {
        final d = devices.where((d) => d.id == seg[1]).firstOrNull;
        if (d == null) return _json(404, {'code': 'not_found'});
        revokeDevice(d.id);
        return Response(204);
      }
      if (req.method == 'PUT' && path == '/push/registration') {
        pushRegistrations.add(jsonDecode(body) as Map<String, Object?>);
        return Response(pushRegistrationStatus);
      }
      if (req.method == 'POST' && path == '/push/test') {
        if (pushRegistrations.isEmpty) {
          return _json(409, {'code': 'no_push_registration'});
        }
        final id = 'test${testPushIds.length + 1}';
        testPushIds.add(id);
        return _json(202, {'msgId': id});
      }
      if (req.method == 'POST' && path == '/push/ack') {
        pushAcks.add((jsonDecode(body) as Map)['msgId'] as String);
        return Response(204);
      }
      if (req.method == 'GET' && path == '/capabilities') {
        return _json(200, _capabilities());
      }
      if (req.method == 'GET' && path == '/bots') {
        return _json(200, [
          {
            'id': 'default',
            'displayName': 'Hermes',
            'color': '#3D5AFE',
            'avatar': null,
            'profile': 'default',
          },
        ]);
      }
      if (req.method == 'GET' && path == '/inbox') {
        return _json(200, [
          for (final i in inboxItems)
            if (i['status'] == 'pending' || i['status'] == 'unanswerable')
              _wireItem(i),
        ]);
      }
      if (req.method == 'GET' && path == '/messages') {
        final after = int.tryParse(req.url.queryParameters['after'] ?? '') ?? 0;
        return _json(200, [
          for (final m in botMessages)
            if ((m['id']! as int) > after) m,
        ]);
      }
      if (req.method == 'POST' && seg.length == 3 && seg[0] == 'inbox') {
        return _inboxAction(seg[1], seg[2], body);
      }
      if (req.method == 'GET' && path == '/events') {
        return _held(req.headers['last-event-id']);
      }
      // /bots/{b}/hermes/...
      if (seg.length >= 4 && seg[0] == 'bots' && seg[2] == 'hermes') {
        final rest = seg.sublist(3);
        if (rest[0] == 'v1' && rest.length >= 2 && rest[1] == 'runs') {
          return await _runs(req, rest.sublist(2), body);
        }
        if (rest[0] == 'api' && rest.length >= 2 && rest[1] == 'jobs') {
          return _jobs(req, rest.sublist(2));
        }
        if (rest[0] == 'api' && rest.length == 2 && rest[1] == 'sessions') {
          if (req.method == 'POST') {
            sessions.insert(0, 's${sessions.length + 1}');
            return _json(201, {'id': sessions.first});
          }
          return _json(200, {
            'sessions': [
              for (final id in sessions) {'id': id, 'title': 'Chat $id'},
            ],
          });
        }
        if (rest[0] == 'api' &&
            rest.length == 5 &&
            rest[1] == 'sessions' &&
            rest[3] == 'chat' &&
            rest[4] == 'stream' &&
            req.method == 'POST') {
          return await _chatTurn(req, rest[2], body);
        }
      }
    } on StateError catch (e) {
      return _json(500, {'code': 'mock_error', 'detail': '$e'});
    }
    return _json(404, {'code': 'not_found'});
  }

  Map<String, Object?> _capabilities() => {
    'apiVersion': 1,
    'companionVersion': '1.0.0',
    'minAppVersion': minAppVersion,
    'hermes': {
      'version': '0.0.0',
      'testedRange': {'min': '0.0.0', 'max': '0.0.0', 'provisional': true},
      'inRange': true,
    },
    'features': {
      'runs': featureRuns,
      'approvals': featureApprovals,
      'clarify': featureClarify,
      'chatTransport': chatTransport,
      'push': ['unifiedpush'],
      'ntfyUrl': null,
    },
  };

  Future<Response> _runs(Request req, List<String> rest, String body) async {
    if (rest.isEmpty && req.method == 'POST') {
      if (busyRunCreates > 0) {
        busyRunCreates--;
        return Response(
          429,
          body: jsonEncode({'code': 'hermes_busy'}),
          headers: {
            'content-type': 'application/json',
            'retry-after': '$busyRetryAfter',
          },
        );
      }
      final key = req.headers['idempotency-key'];
      final existing = key == null ? null : _runKeys[key];
      final id = existing ?? 'r${runInputs.length + 1}';
      if (existing == null) {
        runInputs[id] = (jsonDecode(body) as Map)['input'] as String;
        if (key != null) _runKeys[key] = id;
      }
      return _json(200, {'id': id, 'status': 'running'});
    }
    final id = rest.first;
    if (!runInputs.containsKey(id)) return _json(404, {'code': 'not_found'});
    if (rest.length == 1 && req.method == 'GET') {
      return _json(200, {
        'id': id,
        'status': stoppedRuns.contains(id)
            ? 'stopped'
            : _runDone.contains(id)
            ? 'completed'
            : 'running',
      });
    }
    if (rest.length == 2 && rest[1] == 'stop' && req.method == 'POST') {
      stoppedRuns.add(id);
      return _json(200, {'id': id, 'status': 'stopped'});
    }
    if (rest.length == 2 && rest[1] == 'events' && req.method == 'GET') {
      return _runStream(id, int.tryParse(req.headers['last-event-id'] ?? ''));
    }
    return _json(404, {'code': 'not_found'});
  }

  /// The run's fixture, numbered 1, 2, 3... (as the companion's RunHub does),
  /// from after `Last-Event-ID`.
  Future<Response> _runStream(String id, int? requestedAfter) async {
    var after = requestedAfter;
    final events = await fixtures.load('run');
    final limit = dropRunStreamAfter;
    dropRunStreamAfter = null;
    final out = StringBuffer('retry: 50\n\n');
    var sent = 0;
    final boot = _bootSeq[id];
    if (boot != null && after != null && after <= boot) {
      final snapshot = jsonEncode({
        'run': {'id': id, 'status': 'running'},
        'stepsTruncated': true,
      });
      out.write('id: $boot\nevent: snapshot\ndata: $snapshot\n\n');
      after = boot;
    }
    for (var i = 0; i < events.length; i++) {
      final seq = i + 1;
      if (after != null && seq <= after) continue;
      if (limit != null && sent >= limit) break;
      out.write('id: $seq\nevent: ${events[i].event}\n');
      for (final line in const LineSplitter().convert(events[i].data)) {
        out.write('data: $line\n');
      }
      out.write('\n');
      sent++;
      if (seq > (_served[id] ?? 0)) _served[id] = seq;
      if (seq == events.length) _runDone.add(id);
    }
    if (holdRunStream) return _hold(utf8.encode('$out'));
    return _sse(Stream.value(utf8.encode('$out')));
  }

  Future<Response> _chatTurn(Request req, String session, String body) async {
    final sessionId = Uri.decodeComponent(session);
    chatTurns.add((
      sessionId: sessionId,
      message: (jsonDecode(body) as Map)['message'] as String,
      key: req.headers['idempotency-key'],
    ));
    final runKey = 'chat:$sessionId:${chatTurns.length}';
    chatRunKeys.add(runKey);
    final out = StringBuffer();
    for (final e in await fixtures.load(chatFixture)) {
      out.write('event: ${e.event}\n');
      _writeData(out, e.data);
      out.write('\n');
    }
    return Response.ok(
      Stream.value(utf8.encode('$out')),
      headers: {
        'content-type': 'text/event-stream',
        'cache-control': 'no-cache',
        'x-companion-run-id': runKey,
      },
      context: const {'shelf.io.buffer_output': false},
    );
  }

  /// `data:` lines for [data]: one per line, as the SSE format needs (a line
  /// break in the data must not end the event).
  static void _writeData(StringSink out, String data) {
    for (final line in const LineSplitter().convert(data)) {
      out.write('data: $line\n');
    }
  }

  /// Pushes one event to every open `GET /events` stream.
  void emitEvent(int seq, String kind, Map<String, Object?> payload) {
    final out = StringBuffer('id: $seq\nevent: $kind\n');
    _writeData(out, jsonEncode(payload));
    out.write('\n');
    for (final c in _eventStreams) {
      c.add(utf8.encode('$out'));
    }
  }

  /// An SSE response that sends `retry:` and then nothing, until [stop].
  Response _held([String? lastEventId]) {
    final out = StringBuffer('retry: 50\n\n');
    final from = int.tryParse(lastEventId ?? '');
    final floor = eventsFloor;
    if (from != null && floor != null && from < floor) {
      out.write('event: reset\ndata: {}\n\n');
    } else {
      for (final e in eventsToSend.entries) {
        if (from != null && e.key <= from) continue;
        out.write('id: ${e.key}\nevent: ${e.value}\ndata: {}\n\n');
      }
    }
    return _hold(utf8.encode(out.toString()), events: true);
  }

  Response _hold(List<int> first, {bool events = false}) {
    final c = StreamController<List<int>>();
    _openStreams.add(c);
    if (events) _eventStreams.add(c);
    c.add(first);
    return _sse(c.stream);
  }

  Response _sse(Stream<List<int>> body) => Response.ok(
    body,
    headers: {'content-type': 'text/event-stream', 'cache-control': 'no-cache'},
    context: const {'shelf.io.buffer_output': false},
  );

  /// A test's item as the generated client requires it (every field of the
  /// `InboxItem` schema present, `null` where it has no value).
  Map<String, Object?> _wireItem(Map<String, Object?> i) => {
    'botId': 'default',
    'runId': null,
    'sessionId': null,
    'promptId': null,
    'payload': <String, Object?>{},
    'risk': 'low',
    'answerable': true,
    'createdAt': DateTime.now().toUtc().toIso8601String(),
    'expiresAt': null,
    'resolvedAt': null,
    'resolvedByDevice': null,
    'resolution': null,
    ...i,
  };

  /// `POST /inbox/{id}/resolve` and `/retry` over [inboxItems], with the
  /// companion's refusals: 404, 409 `already_resolved`, 410 `expired` and
  /// 422 `unanswerable` (§4).
  Response _inboxAction(String id, String action, String body) {
    final item = inboxItems.where((i) => i['id'] == id).firstOrNull;
    if (item == null) return _json(404, {'code': 'inbox_item_not_found'});
    final expiresAt = item['expiresAt'] == null
        ? null
        : DateTime.parse(item['expiresAt'] as String);
    final isExpired =
        item['status'] == 'expired' ||
        (item['status'] == 'pending' &&
            expiresAt != null &&
            !expiresAt.isAfter(DateTime.now().toUtc()));
    if (action == 'retry') {
      if (!isExpired) return _json(409, {'code': 'not_expired'});
      item['status'] = 'superseded';
      return _json(200, {'runId': retryRunId});
    }
    if (action != 'resolve') return _json(404, {'code': 'not_found'});
    if (isExpired) {
      item['status'] = 'expired';
      return _json(410, {'code': 'expired'});
    }
    if (item['status'] == 'unanswerable' &&
        (jsonDecode(body) as Map)['dismiss'] != true) {
      return _json(422, {'code': 'unanswerable'});
    }
    if (item['status'] != 'pending' && item['status'] != 'unanswerable') {
      return _json(409, {'code': 'already_resolved'});
    }
    final answer = jsonDecode(body) as Map<String, Object?>;
    item['status'] = answer['dismiss'] == true ? 'dismissed' : 'resolved';
    item['resolution'] = answer;
    return _json(200, _wireItem(item));
  }

  /// Marks the device with [id] revoked: its token gets 401
  /// `device_revoked` from now on.
  void revokeDevice(String id) {
    for (final d in devices.where((d) => d.id == id)) {
      d.revokedAt = DateTime.now().toUtc();
      revokedTokens.add(d.token);
    }
  }

  Response _pair(String body) {
    final b = jsonDecode(body) as Map;
    final code = (b['code'] as String).replaceAll(RegExp(r'[\s-]'), '');
    if (code == usedCode) return _json(409, {'code': 'pairing_code_used'});
    if (code == expiredCode) {
      return _json(410, {'code': 'pairing_code_expired'});
    }
    if (code != pairingCode) {
      return _json(404, {'code': 'pairing_code_invalid'});
    }
    pairingAttempts.add(b.cast<String, Object?>());
    final n = devices.length;
    final d = MockDevice(
      'dev$n',
      b['deviceName'] as String,
      b['platform'] as String,
      'bbb_paired${n}_${'x' * 30}',
    );
    devices.add(d);
    _pairedTokens.add(d.token);
    return _json(200, {
      'deviceId': d.id,
      'token': d.token,
      'scopes': ['chat', 'approve'],
      'companionVersion': '1.0.0',
    });
  }

  /// `POST /actions/{token}`: no device token, the token is the credential.
  Response _action(String token) {
    actionPresses.add(token);
    if (actionFailures > 0) {
      actionFailures--;
      return _json(503, {'code': 'resolver_unavailable'});
    }
    final outcome = actionOutcomes[token];
    if (outcome == null) return _json(404, {'code': 'action_token_invalid'});
    return _json(200, {'outcome': outcome});
  }

  Response _json(int status, Object body) => Response(
    status,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json'},
  );
}
