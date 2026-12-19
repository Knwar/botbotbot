import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';

/// One HTTP call as the fake sees it.
class FakeCall {
  FakeCall(this.method, this.uri, this.headers, this.body);

  final String method;
  final Uri uri;

  /// Lower-case names.
  final Map<String, String> headers;
  final String body;

  String get path => uri.path;
  Object? get json => body.isEmpty ? null : jsonDecode(body);
  String? get bearer {
    final a = headers['authorization'];
    return a != null && a.startsWith('Bearer ') ? a.substring(7) : null;
  }

  Map<String, String> get cookies => {
    for (final part in (headers['cookie'] ?? '').split(';'))
      if (part.contains('='))
        part.substring(0, part.indexOf('=')).trim(): part.substring(
          part.indexOf('=') + 1,
        ),
  };
}

class FakeReply {
  FakeReply(this.status, {this.body, this.headers = const {}});

  factory FakeReply.json(Object? body, {int status = 200}) =>
      FakeReply(status, body: jsonEncode(body));

  final int status;
  final String? body;
  final Map<String, List<String>> headers;
}

/// An RPC error the fake answers with.
class FakeRpcError implements Exception {
  const FakeRpcError(this.code, this.message, [this.data]);
  final int code;
  final String message;

  /// `error.data` (Hermes's refusals: `{reason, ...}`).
  final Object? data;
}

/// Answers the socket method itself: a result, or throws [FakeRpcError]. A
/// future that never completes is a call Hermes never answers.
typedef FakeRpcMethod = FutureOr<Object?> Function(Map<String, Object?> p);

/// A small Hermes 1.0.3 Web Access, enough for the app's sign-in, the
/// dashboard calls the first handlers make, and `/api/ws`: the native
/// sign-in flow (PKCE, rotating refresh, cookie logout), a deployment token,
/// profiles with `ui_meta` and avatars, and JSON-RPC.
///
/// Serve it over real sockets with [FakeHermesServer], or in memory (no
/// socket) with [FakeHermesAdapter] for widget tests.
class FakeHermes {
  FakeHermes({DateTime Function()? now}) : now = now ?? DateTime.now;

  DateTime Function() now;
  String version = '1.0.3';
  bool authRequired = true;
  List<Map<String, Object?>> providers = [
    {'name': 'basic', 'display_name': 'Password', 'supports_password': true},
    {
      'name': 'oidc',
      'display_name': 'Company account',
      'supports_password': false,
    },
  ];
  bool sessionTokenProvider = true;
  String deploymentToken = 'deploy-token-0123456789';
  String username = 'admin';
  String password = 'secret-pw';
  String cookieSuffix = '_ab12cd34';
  Duration tokenLife = const Duration(hours: 1);
  bool rateLimited = false;

  /// Answers `/api/status` like a web server that is not Hermes.
  bool notHermes = false;

  /// Paths answered with this status instead (probing features).
  final statusOf = <String, int>{'/api/files/download': 422};

  /// More signed-in `/api/*` routes, tried in order before the built-in
  /// ones: a reply, or null for the next.
  final routes = <FakeReply? Function(FakeCall c)>[];

  /// Every HTTP call, as `METHOD /path`.
  final calls = <String>[];


  /// Every HTTP call as it came.
  final received = <FakeCall>[];

  /// Access token → refresh token, for live native sign-ins.
  final sessions = <String, String>{};
  final _refreshes = <String>{};
  final _pkce = <String, ({String challenge, String redirect, String state})>{};
  final _codes = <String, ({String challenge, String provider})>{};
  int _serial = 0;

  // --- profiles ---------------------------------------------------------

  final profiles = <Map<String, Object?>>[
    {
      'name': 'default',
      'path': '/opt/data',
      'is_default': true,
      'display_name': null,
      'ui_meta': <String, Object?>{},
      'has_avatar': false,
    },
  ];

  /// Profile name → data URL.
  final avatars = <String, String>{};
  List<Object?> cronJobs = [];

  void addProfile(
    String name, {
    String? displayName,
    Map<String, Object?>? botbotbot,
    List<int>? avatarPng,
  }) {
    profiles.add({
      'name': name,
      'path': '/opt/data/profiles/$name',
      'is_default': false,
      'display_name': displayName,
      'ui_meta': {'botbotbot': ?botbotbot, 'hermes-bots': <String, Object?>{}},
      'has_avatar': avatarPng != null,
    });
    if (avatarPng != null) {
      avatars[name] = 'data:image/png;base64,${base64.encode(avatarPng)}';
    }
  }

  // --- socket -------------------------------------------------------------

  List<String> runtimeCapabilities = ['durable-admission-v1'];
  bool answerPings = true;
  bool heartbeat = true;

  /// Extra socket methods (or overrides), by name.
  final methods = <String, FakeRpcMethod>{};

  /// Every socket call, as its method name.
  final socketCalls = <String>[];

  /// The tokens each socket upgrade carried (refused ones too).
  final socketTokens = <String?>[];
  final _sockets = <WebSocket>[];

  int get openSockets => _sockets.length;

  bool tokenValid(String? t) =>
      t != null &&
      (sessions.containsKey(t) ||
          (sessionTokenProvider && t == deploymentToken));

  /// Sends an `event` to every open socket ([to]: only those), with
  /// [params] added to the frame's (`seq`, `replay_epoch`, ...).
  void emit(
    String type, {
    String? sessionId,
    Object? payload,
    Map<String, Object?> params = const {},
    Iterable<WebSocket>? to,
  }) {
    for (final ws in [...(to ?? _sockets)]) {
      if (ws.closeCode != null || !_sockets.contains(ws)) continue;
      ws.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'method': 'event',
          'params': {
            'type': type,
            'session_id': ?sessionId,
            'payload': ?payload,
            ...params,
          },
        }),
      );
    }
  }

  /// The socket whose call a [FakeRpcMethod] answers (read it before the
  /// method's first await).
  WebSocket? callingSocket;

  /// Extra HTTP routes, tried in order after the sign-in check: the first
  /// non-null reply answers.
  final httpRoutes = <FakeReply? Function(FakeCall c)>[];

  /// Answers to server requests sent with [request], by id.
  final serverAnswers = <Object, Map<String, Object?>>{};

  /// Sends a server request (an id and a method) to every open socket.
  void request(Object id, String method, [Object? params]) {
    for (final ws in _sockets) {
      ws.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'id': id,
          'method': method,
          'params': ?params,
        }),
      );
    }
  }

  /// Closes every open socket from the server side.
  Future<void> dropSockets() async {
    for (final ws in [..._sockets]) {
      await ws.close(1011);
    }
    _sockets.clear();
  }

  /// Ends every native sign-in (as an admin revoking sessions would).
  void revokeAll() {
    sessions.clear();
    _refreshes.clear();
  }

  Future<void> acceptSocket(WebSocket ws) async {
    _sockets.add(ws);
    ws.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': 'event',
        'params': {
          'type': 'gateway.ready',
          'payload': {'heartbeat': heartbeat, 'replay_epoch': 'e1'},
        },
      }),
    );
    await for (final data in ws) {
      final Object? f;
      try {
        f = jsonDecode('$data');
      } on FormatException {
        continue;
      }
      if (f is! Map) continue;
      final id = f['id'];
      final method = f['method'];
      if (method == null && id != null) {
        serverAnswers[id as Object] = f.cast<String, Object?>();
        continue;
      }
      if (method is! String) continue;
      socketCalls.add(method);
      if (method == 'gateway.ping' && !answerPings) continue;
      unawaited(_answer(ws, id, method, f['params']));
    }
    _sockets.remove(ws);
  }

  Future<void> _answer(
    WebSocket ws,
    Object? id,
    String method,
    Object? params,
  ) async {
    final p = params is Map
        ? params.cast<String, Object?>()
        : const <String, Object?>{};
    Map<String, Object?> frame;
    try {
      callingSocket = ws;
      final result = await (methods[method] ?? _method(method))(p);
      frame = {'jsonrpc': '2.0', 'id': id, 'result': result};
    } on FakeRpcError catch (e) {
      frame = {
        'jsonrpc': '2.0',
        'id': id,
        'error': {'code': e.code, 'message': e.message, 'data': ?e.data},
      };
    }
    if (ws.closeCode == null) ws.add(jsonEncode(frame));
  }

  FakeRpcMethod _method(String name) => switch (name) {
    'gateway.ping' => (_) => {'ok': true},
    'runtime.describe' => (_) => {
      'capabilities': runtimeCapabilities,
      'version': version,
    },
    'profiles.list' => (_) => {'profiles': profiles},
    'profiles.get_asset' => (p) {
      final n = p['name'];
      if (!profiles.any((x) => x['name'] == n)) {
        throw const FakeRpcError(4064, 'profile not found');
      }
      final data = avatars[n];
      return data == null
          ? {'found': false}
          : {'found': true, 'mime': 'image/png', 'data': data};
    },
    'session.active_list' => (p) => {'sessions': <Object?>[]},
    'echo' => (p) => p,
    'never' => (_) => Completer<Object?>().future,
    _ => (_) => throw FakeRpcError(-32601, 'unknown method: $name'),
  };

  // --- HTTP -----------------------------------------------------------------

  FakeReply handle(FakeCall c) {
    calls.add('${c.method} ${c.path}');
    received.add(c);
    final forced = statusOf[c.path];
    switch ((c.method, c.path)) {
      case ('GET', '/api/status') when notHermes:
        return FakeReply(200, body: '<html></html>');
      case ('GET', '/api/status'):
        return FakeReply.json({
          'version': version,
          'auth_required': authRequired,
          'auth_providers': [
            for (final p in providers) p['name'],
            if (sessionTokenProvider) 'session-token',
          ],
          'gateway_running': true,
          'gateway_state': 'running',
          'active_sessions': 1,
          'gateway_platforms': {
            'telegram': {'state': 'connected'},
          },
          'overall': 'ok',
        });
      case ('GET', '/api/auth/providers'):
        return FakeReply.json({'providers': providers});
      case ('GET', '/auth/native/authorize'):
        return _authorize(c);
      case ('POST', '/auth/password-login'):
        return _passwordLogin(c);
      case ('POST', '/auth/native/token'):
        return _token(c);
      case ('POST', '/auth/native/refresh'):
        return _refresh(c);
      case ('POST', '/auth/logout'):
        return _logout(c);
    }
    if (!c.path.startsWith('/api/')) return FakeReply(404);
    if (!tokenValid(c.bearer)) {
      return FakeReply.json({'detail': 'unauthorized'}, status: 401);
    }
    if (forced != null) {
      return FakeReply.json({'detail': 'status $forced'}, status: forced);
    }
    for (final route in [...routes, ...httpRoutes]) {
      if (route(c) case final reply?) return reply;
    }
    switch ((c.method, c.path)) {
      case ('GET', '/api/auth/me'):
        return FakeReply.json({
          'provider': c.bearer == deploymentToken ? 'session-token' : 'basic',
          'user_id': username,
        });
      case ('GET', '/api/profiles'):
        return FakeReply.json({
          'profiles': [
            for (final p in profiles)
              {
                ...p,
                'ui_meta': {
                  'hermes-bots': (p['ui_meta'] as Map?)?['hermes-bots'],
                },
              },
          ],
        });
      case ('GET', '/api/cron/jobs'):
        return FakeReply.json(cronJobs);
    }
    return FakeReply.json(<String, Object?>{});
  }

  FakeReply _authorize(FakeCall c) {
    final q = c.uri.queryParameters;
    final provider = q['provider'] ?? 'basic';
    if (!providers.any((p) => p['name'] == provider)) {
      return FakeReply.json({'detail': 'unknown provider'}, status: 404);
    }
    final redirect = q['redirect_uri'] ?? '';
    if (!redirect.startsWith('http://127.0.0.1:')) {
      return FakeReply.json({'detail': 'redirect_uri'}, status: 400);
    }
    final id = 'pkce${++_serial}';
    _pkce[id] = (
      challenge: q['code_challenge'] ?? '',
      redirect: redirect,
      state: q['state'] ?? '',
    );
    return FakeReply(
      302,
      headers: {
        'location': ['/login?next=x'],
        'set-cookie': [
          'hermes_session_pkce$cookieSuffix=$id; Path=/; HttpOnly',
        ],
      },
    );
  }

  /// What a browser does after the user signs in to [provider] at the
  /// authorize URL: the loopback redirect, with a code.
  Uri approveInBrowser(Uri authorize) {
    final q = authorize.queryParameters;
    final code = 'code${++_serial}';
    _codes[code] = (
      challenge: q['code_challenge'] ?? '',
      provider: q['provider'] ?? 'oidc',
    );
    return Uri.parse(q['redirect_uri']!)
        .replace(queryParameters: {'code': code, 'state': q['state']});
  }

  FakeReply _passwordLogin(FakeCall c) {
    if (rateLimited) {
      return FakeReply(
        429,
        body: '{"detail":"slow down"}',
        headers: {
          'retry-after': ['30'],
        },
      );
    }
    final body = c.json as Map? ?? const {};
    final pending = _pkce.remove(c.cookies['hermes_session_pkce$cookieSuffix']);
    if (pending == null) {
      return FakeReply.json({'detail': 'no pkce'}, status: 400);
    }
    if (body['username'] != username || body['password'] != password) {
      return FakeReply.json({'detail': 'invalid credentials'}, status: 401);
    }
    final code = 'code${++_serial}';
    _codes[code] = (
      challenge: pending.challenge,
      provider: '${body['provider']}',
    );
    final next = Uri.parse(pending.redirect)
        .replace(queryParameters: {'code': code, 'state': pending.state});
    return FakeReply.json({'ok': true, 'next': next.toString()});
  }

  FakeReply _token(FakeCall c) {
    final body = c.json as Map? ?? const {};
    final code = _codes.remove(body['code']);
    final verifier = '${body['code_verifier']}';
    final challenge = base64Url
        .encode(crypto.sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    if (code == null || code.challenge != challenge) {
      return FakeReply.json({'detail': 'invalid_grant'}, status: 400);
    }
    return FakeReply.json(_issue(code.provider));
  }

  FakeReply _refresh(FakeCall c) {
    final body = c.json as Map? ?? const {};
    final rt = body['refresh_token'];
    if (!_refreshes.remove(rt)) {
      return FakeReply.json({'detail': 'session_expired'}, status: 401);
    }
    sessions.removeWhere((_, v) => v == rt);
    return FakeReply.json(_issue('${body['provider']}'));
  }

  Map<String, Object?> _issue(String provider) {
    final at = 'at${++_serial}';
    final rt = 'rt$_serial';
    sessions[at] = rt;
    _refreshes.add(rt);
    return {
      'access_token': at,
      'refresh_token': rt,
      'expires_at': now().add(tokenLife).millisecondsSinceEpoch / 1000,
      'provider': provider,
      'user_id': username,
    };
  }

  FakeReply _logout(FakeCall c) {
    final cookies = c.cookies;
    final at = cookies['hermes_session_at$cookieSuffix'];
    final rt = cookies['hermes_session_rt$cookieSuffix'];
    if (at != null) _refreshes.remove(sessions.remove(at));
    if (rt != null) {
      _refreshes.remove(rt);
      sessions.removeWhere((_, v) => v == rt);
    }
    return FakeReply.json({'ok': true}).withHeaders({
      'set-cookie': [
        'hermes_session_at$cookieSuffix=; Max-Age=0; Path=/',
        'hermes_session_rt$cookieSuffix=; Max-Age=0; Path=/',
      ],
    });
  }
}

extension on FakeReply {
  FakeReply withHeaders(Map<String, List<String>> h) =>
      FakeReply(status, body: body, headers: {...headers, ...h});
}

/// [FakeHermes] over a real loopback socket: HTTP and `/api/ws`.
class FakeHermesServer {
  FakeHermesServer._(this.hermes, this._server);

  static Future<FakeHermesServer> start([FakeHermes? hermes]) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = FakeHermesServer._(hermes ?? FakeHermes(), server);
    server.listen(fake._serve);
    return fake;
  }

  final FakeHermes hermes;
  final HttpServer _server;

  /// Refuse socket upgrades with this status (null: check the token).
  int? refuseSockets;

  String get address => 'http://127.0.0.1:${_server.port}';

  Future<void> _serve(HttpRequest req) async {
    if (req.uri.path == '/api/ws') {
      final token = req.uri.queryParameters['token'];
      hermes.socketTokens.add(token);
      final refuse = refuseSockets ?? (hermes.tokenValid(token) ? null : 403);
      if (refuse != null || !WebSocketTransformer.isUpgradeRequest(req)) {
        req.response.statusCode = refuse ?? 400;
        await req.response.close();
        return;
      }
      unawaited(WebSocketTransformer.upgrade(req).then(hermes.acceptSocket));
      return;
    }
    final body = await utf8.decoder.bind(req).join();
    final headers = <String, String>{};
    req.headers.forEach((name, values) => headers[name] = values.join(', '));
    // Cookies are joined with "; ", not ", ".
    if (req.headers['cookie'] case final c?) headers['cookie'] = c.join('; ');
    final reply = hermes.handle(FakeCall(req.method, req.uri, headers, body));
    req.response.statusCode = reply.status;
    reply.headers.forEach((name, values) {
      for (final v in values) {
        req.response.headers.add(name, v);
      }
    });
    if (reply.body != null) {
      req.response.headers.contentType = ContentType.json;
      req.response.write(reply.body);
    }
    await req.response.close();
  }

  Future<void> close() async {
    await hermes.dropSockets();
    await _server.close(force: true);
  }
}

/// [FakeHermes] in memory, as a dio transport (HTTP only; no socket).
class FakeHermesAdapter implements HttpClientAdapter {
  FakeHermesAdapter(this.hermes);

  final FakeHermes hermes;

  /// No answer at all (a connection error), as for a machine that is off.
  bool offline = false;

  /// When set, every call waits for it first (loading states).
  Completer<void>? gate;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await gate?.future;
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'offline',
      );
    }
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    final reply = hermes.handle(
      FakeCall(options.method, options.uri, {
        for (final e in options.headers.entries)
          if (e.value != null) e.key.toLowerCase(): '${e.value}',
      }, utf8.decode(bytes, allowMalformed: true)),
    );
    return ResponseBody.fromString(
      reply.body ?? '',
      reply.status,
      headers: {
        if (reply.body != null)
          Headers.contentTypeHeader: [Headers.jsonContentType],
        ...reply.headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A 1x1 PNG.
final tinyPng = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);
