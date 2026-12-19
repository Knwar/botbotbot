import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

import '../../core/network/backoff.dart';
import '../../core/network/background_stream_guard.dart';
import '../hermes_errors.dart';

/// Where a [HermesSocket] is.
enum HermesSocketState {
  /// Not started: the first [HermesSocket.call] or [HermesSocket.connect]
  /// opens it.
  idle,

  /// Opening, or waiting for `gateway.ready`.
  connecting,

  /// Open and ready for calls.
  ready,

  /// Dropped or refused; the next try comes after a backoff.
  waiting,

  /// Closed while the app is in the background ([HermesSocket.pause]).
  paused,

  /// Closed for good ([HermesSocket.close]).
  closed,
}

/// An `event` notification from Hermes (`params.type`, `params.session_id`,
/// `params.payload`): streamed reply parts, `approval.request`,
/// `sessions.changed`, `gateway.ready` and the rest.
class HermesEvent {
  const HermesEvent(
    this.type, {
    this.sessionId,
    this.payload,
    this.params = const {},
  });

  final String type;
  final String? sessionId;
  final Object? payload;

  /// The whole `params` of the frame: also `seq`, `replay_epoch`,
  /// `execution_generation` and `admission_id` on a session's events.
  final Map<String, Object?> params;

  /// The session event's sequence number (for `session.events.since`).
  int? get seq => params['seq'] is int ? params['seq']! as int : null;

  @override
  String toString() => 'HermesEvent($type, session: $sessionId)';
}

/// A request Hermes sends to the app (a frame with `id` and a `method`
/// other than `event`). A listener of [HermesSocket.serverRequests] answers
/// it with [respond] or [fail]; with no listener it is answered "method not
/// found" at once.
class HermesServerRequest {
  HermesServerRequest._(this.id, this.method, this.params, this._send);

  final Object id;
  final String method;
  final Object? params;
  final void Function(Map<String, Object?>) _send;

  void respond(Object? result) =>
      _send({'jsonrpc': '2.0', 'id': id, 'result': result});

  void fail(int code, String message) => _send({
    'jsonrpc': '2.0',
    'id': id,
    'error': {'code': code, 'message': message},
  });
}

/// Opens the WebSocket at [uri]. Throws [HermesSocketRefused] when the
/// server answers the upgrade with an HTTP status (Hermes answers 403 for a
/// token it does not accept, and when app chat is turned off).
typedef HermesSocketConnector = Future<WebSocket> Function(Uri uri);

/// The upgrade was answered with [status] instead of a WebSocket.
final class HermesSocketRefused implements Exception {
  const HermesSocketRefused(this.status);
  final int status;

  @override
  String toString() => 'HermesSocketRefused($status)';
}

/// JSON-RPC 2.0 over Hermes's app channel, `/api/ws` (the socket Hermes's
/// desktop app uses: `tui_gateway/ws.py`, `gateway/session_controls.py`).
/// One per machine, shared by everything that talks to that machine.
///
/// - [call] sends a request and completes with its `result`, or throws
///   [HermesRpcError] (its `error`), [HermesTimeout], [HermesSocketClosed]
///   (the socket dropped first; whether Hermes ran it is not known), or
///   [HermesUnreachable] (the socket could not open; it keeps trying with
///   backoff, and a new call tries at once).
/// - [events] carries every `event` notification.
/// - It authenticates with the access token in `?token=` (the token
///   [HermesRest] holds; a refused upgrade asks [onRefused] to check and
///   renew it, then tries again). When there is no sign-in any more (no
///   token, or [onRefused] throws [HermesSignedOut]) it stops trying and
///   goes back to idle: the next [call] starts again.
/// - `gateway.ping` every [heartbeatInterval] when `gateway.ready` says
///   `heartbeat: true`; no answer within [heartbeatDeadline] drops the
///   socket. A dropped socket reconnects with backoff.
/// - [pause] closes it while the app is in the background; [resume] opens
///   it again if it was in use ([BackgroundPausable]).
class HermesSocket implements BackgroundPausable {
  HermesSocket({
    required this.uri,
    required this._token,
    this._onRefused,
    HermesSocketConnector? connect,
    this.heartbeatInterval = const Duration(seconds: 15),
    this.heartbeatDeadline = const Duration(seconds: 45),
    this.requestTimeout = const Duration(seconds: 30),
    this.readyTimeout = const Duration(seconds: 15),
    Backoff? backoff,
  }) : _connect = connect ?? connectHermesSocket,
       _backoff =
           backoff ??
           Backoff(
             base: const Duration(milliseconds: 500),
             cap: const Duration(seconds: 30),
           );

  /// `ws(s)://<address>/api/ws` without the token.
  final Uri uri;
  final Duration heartbeatInterval;
  final Duration heartbeatDeadline;
  final Duration requestTimeout;
  final Duration readyTimeout;

  final Future<String?> Function() _token;
  final Future<bool> Function()? _onRefused;
  final HermesSocketConnector _connect;
  final Backoff _backoff;

  // Not sync: a listener that awaits a state must not run inside the add
  // (it may change the state again).
  final _states = StreamController<HermesSocketState>.broadcast();
  final _events = StreamController<HermesEvent>.broadcast();
  final _serverRequests = StreamController<HermesServerRequest>.broadcast();

  HermesSocketState _state = HermesSocketState.idle;
  _Connection? _conn;
  bool _running = false;
  bool _paused = false;
  bool _closed = false;
  int _nextId = 0;
  Completer<void>? _wake;
  Map<String, Object?>? _ready;

  /// The last failure that kept the socket from opening (for logs).
  Object? lastError;

  /// The last try to open failed (not a drop of an open socket): calls
  /// waiting for it fail as unreachable instead of waiting for the next.
  bool _openFailed = false;

  HermesSocketState get state => _state;
  Stream<HermesSocketState> get states => _states.stream;
  Stream<HermesEvent> get events => _events.stream;
  Stream<HermesServerRequest> get serverRequests => _serverRequests.stream;

  /// The `gateway.ready` payload of the open connection (null while not
  /// open): `heartbeat`, `replay_epoch`, `session_authority`, ...
  Map<String, Object?>? get readyPayload => _ready;

  /// Opens the socket (if it is not) and waits until it is ready.
  Future<void> connect({Duration? timeout}) async {
    await _readyConnection(timeout ?? readyTimeout + requestTimeout);
  }

  /// Sends [method] with [params] and returns its `result`.
  Future<Object?> call(
    String method, [
    Map<String, Object?>? params,
    Duration? timeout,
  ]) async {
    final limit = timeout ?? requestTimeout;
    final watch = Stopwatch()..start();
    final conn = await _readyConnection(limit);
    if (conn.closed.isCompleted) {
      // Dropped or closed while this call waited for its turn: not sent.
      throw HermesSocketClosed(_closed ? 'closed' : 'the socket closed');
    }
    final left = limit - watch.elapsed;
    final id = ++_nextId;
    final done = Completer<Object?>();
    conn.pending[id] = done;
    conn.send({
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': params ?? const <String, Object?>{},
    });
    try {
      return await done.future.timeout(
        left.isNegative ? Duration.zero : left,
        onTimeout: () =>
            throw HermesTimeout('$method: no answer in ${limit.inSeconds} s'),
      );
    } finally {
      conn.pending.remove(id);
    }
  }

  /// [call] for methods whose result is an object.
  Future<Map<String, Object?>> callMap(
    String method, [
    Map<String, Object?>? params,
    Duration? timeout,
  ]) async {
    final r = await call(method, params, timeout);
    if (r is Map) return r.cast<String, Object?>();
    throw HermesProtocolError('$method: the result is not an object');
  }

  @override
  void pause() {
    if (_closed || _paused) return;
    _paused = true;
    _drop(const HermesSocketClosed('paused for the background'));
    if (_running) _setState(HermesSocketState.paused);
    _wakeUp();
  }

  @override
  void resume() {
    if (_closed || !_paused) return;
    _paused = false;
    if (_state == HermesSocketState.paused) {
      _setState(HermesSocketState.idle);
      _start();
    }
  }

  /// Closes it for good: pending calls fail, no more reconnects.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _drop(const HermesSocketClosed('closed'));
    _setState(HermesSocketState.closed);
    _wakeUp();
    await _states.close();
    await _events.close();
    await _serverRequests.close();
  }

  // ---------------------------------------------------------------------------

  Future<_Connection> _readyConnection(Duration timeout) async {
    if (_closed) throw const HermesSocketClosed('closed');
    if (_paused) throw const HermesSocketClosed('paused for the background');
    final open = _conn;
    if (_state == HermesSocketState.ready && open != null) return open;
    _start();
    // Waiting out a backoff: a call tries again now.
    if (_state == HermesSocketState.waiting) _wakeUp();
    try {
      await states
          .firstWhere(
            (s) =>
                s == HermesSocketState.ready ||
                s == HermesSocketState.closed ||
                s == HermesSocketState.paused ||
                s == HermesSocketState.idle ||
                (s == HermesSocketState.waiting && _openFailed),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw HermesTimeout(
        'the socket did not open in ${timeout.inSeconds} s'
        '${lastError == null ? '' : ' ($lastError)'}',
      );
    } on StateError {
      throw const HermesSocketClosed('closed');
    }
    final conn = _conn;
    if (_state == HermesSocketState.idle && lastError is HermesSignedOut) {
      throw lastError! as HermesSignedOut;
    }
    if (_state == HermesSocketState.waiting && _openFailed) {
      throw HermesUnreachable('the socket could not open ($lastError)');
    }
    if (_state != HermesSocketState.ready || conn == null) {
      throw HermesSocketClosed(
        _paused ? 'paused for the background' : 'closed',
      );
    }
    return conn;
  }

  void _start() {
    if (_running || _closed || _paused) return;
    _running = true;
    unawaited(_run().whenComplete(() => _running = false));
  }

  Future<void> _run() async {
    var attempt = 0;
    var signedOut = false;
    while (!_closed && !_paused) {
      _setState(HermesSocketState.connecting);
      var refusedAgain = false;
      var opened = false;
      try {
        final token = await _token();
        if (token == null) throw const HermesSignedOut('not signed in');
        final ws = await _connect(
          uri.replace(
            queryParameters: {...uri.queryParameters, 'token': token},
          ),
        ).timeout(readyTimeout);
        if (_closed || _paused) {
          await ws.close(1000);
          break;
        }
        final conn = _Connection(ws, this);
        _conn = conn;
        await conn.ready.future.timeout(readyTimeout);
        _ready = conn.readyPayload;
        lastError = null;
        attempt = 0;
        opened = true;
        _setState(HermesSocketState.ready);
        if (conn.readyPayload['heartbeat'] == true) conn.startHeartbeat();
        await conn.closed.future;
      } on HermesSocketRefused catch (e) {
        lastError = e;
        // A refused upgrade: the token may have expired. Retry at once when
        // it was renewed; otherwise back off like any other failure.
        final onRefused = _onRefused;
        try {
          refusedAgain = onRefused != null && await onRefused();
        } on HermesSignedOut catch (s) {
          lastError = s;
          signedOut = true;
        } on Object {
          // Could not check: back off and try again.
        }
      } on HermesSignedOut catch (e) {
        lastError = e;
        signedOut = true;
      } on Object catch (e) {
        lastError = e;
      }
      final conn = _conn;
      _conn = null;
      _ready = null;
      conn?.finish(const HermesSocketClosed('the socket closed'));
      if (_closed || _paused) break;
      if (signedOut) {
        // Nothing to connect with: callers waiting for ready are told now.
        _setState(HermesSocketState.idle);
        return;
      }
      if (refusedAgain) continue;
      _openFailed = !opened;
      _setState(HermesSocketState.waiting);
      await _sleep(_backoff.delay(attempt++));
    }
    if (_paused && !_closed) _setState(HermesSocketState.paused);
  }

  Future<void> _sleep(Duration d) {
    final wake = _wake = Completer<void>();
    final timer = Timer(d, () {
      if (!wake.isCompleted) wake.complete();
    });
    return wake.future.whenComplete(timer.cancel);
  }

  void _wakeUp() {
    final w = _wake;
    if (w != null && !w.isCompleted) w.complete();
  }

  void _drop(HermesException why) {
    final conn = _conn;
    _conn = null;
    _ready = null;
    conn?.finish(why);
  }

  void _setState(HermesSocketState s) {
    if (s == _state) return;
    _state = s;
    if (!_states.isClosed) _states.add(s);
  }

  void _onEvent(HermesEvent e) {
    if (!_events.isClosed) _events.add(e);
  }

  void _onServerRequest(HermesServerRequest r) {
    if (_serverRequests.hasListener && !_serverRequests.isClosed) {
      _serverRequests.add(r);
    } else {
      r.fail(-32601, 'method not found');
    }
  }
}

/// One open WebSocket: its pending calls and heartbeat.
class _Connection {
  _Connection(this.ws, this.owner) {
    _sub = ws.listen(
      _onMessage,
      onDone: () => finish(
        HermesSocketClosed('the socket closed (${ws.closeCode ?? 'no code'})'),
      ),
      onError: (Object e) => finish(HermesSocketClosed('$e')),
      cancelOnError: true,
    );
  }

  final WebSocket ws;
  final HermesSocket owner;
  late final StreamSubscription<Object?> _sub;
  final pending = <Object, Completer<Object?>>{};
  final ready = Completer<void>();
  final closed = Completer<void>();
  Map<String, Object?> readyPayload = const {};
  Timer? _heartbeat;
  final _sinceLive = Stopwatch()..start();
  int _pings = 0;
  String? _ping;

  void send(Map<String, Object?> frame) {
    if (closed.isCompleted) return;
    ws.add(jsonEncode(frame));
  }

  void startHeartbeat() {
    _heartbeat = Timer.periodic(owner.heartbeatInterval, (_) {
      if (_ping != null && _sinceLive.elapsed >= owner.heartbeatDeadline) {
        finish(const HermesSocketClosed('no heartbeat answer'));
        return;
      }
      if (_ping != null) return;
      final id = 'heartbeat-${++_pings}';
      _ping = id;
      send({'jsonrpc': '2.0', 'id': id, 'method': 'gateway.ping'});
    });
  }

  void _onMessage(Object? data) {
    final text = data is String
        ? data
        : data is List<int>
        ? utf8.decode(data, allowMalformed: true)
        : '';
    for (final line in const LineSplitter().convert(text)) {
      if (line.trim().isEmpty) continue;
      final Object? frame;
      try {
        frame = jsonDecode(line);
      } on FormatException {
        continue;
      }
      if (frame is Map) _onFrame(frame.cast<String, Object?>());
    }
  }

  void _onFrame(Map<String, Object?> f) {
    final method = f['method'];
    final id = f['id'];
    if (method == 'event') {
      final p = f['params'];
      if (p is! Map) return;
      final type = p['type'];
      if (type is! String) return;
      if (type == 'gateway.ready' && !ready.isCompleted) {
        final payload = p['payload'];
        readyPayload = payload is Map
            ? payload.cast<String, Object?>()
            : const {};
        ready.complete();
      }
      owner._onEvent(
        HermesEvent(
          type,
          sessionId: p['session_id'] is String
              ? p['session_id'] as String
              : null,
          payload: p['payload'],
          params: p.cast<String, Object?>(),
        ),
      );
      return;
    }
    if (method is String && id != null) {
      owner._onServerRequest(
        HermesServerRequest._(id, method, f['params'], send),
      );
      return;
    }
    if (id == null) return;
    // A response: any answer shows the transport is alive.
    _sinceLive
      ..reset()
      ..start();
    if (id == _ping) {
      _ping = null;
      return;
    }
    final waiter = pending.remove(id);
    if (waiter == null || waiter.isCompleted) return;
    final error = f['error'];
    if (error is Map) {
      final code = error['code'];
      waiter.completeError(
        HermesRpcError(
          code is int ? code : -32000,
          error['message'] is String ? error['message'] as String : 'error',
          data: error['data'],
        ),
      );
    } else {
      waiter.complete(f['result']);
    }
  }

  /// Ends this connection: pending calls fail with [why].
  void finish(HermesException why) {
    if (closed.isCompleted) return;
    // Calls made from here on wait for the next connection.
    if (owner._conn == this) {
      owner._conn = null;
      owner._ready = null;
    }
    _heartbeat?.cancel();
    for (final w in pending.values) {
      if (!w.isCompleted) w.completeError(why);
    }
    pending.clear();
    if (!ready.isCompleted) ready.completeError(why);
    // Nobody awaits a failed ready of a dropped connection.
    ready.future.ignore();
    closed.complete();
    unawaited(_sub.cancel());
    unawaited(ws.close(1000).catchError((Object _) {}));
  }
}

/// Opens [uri] with dart:io, doing the HTTP upgrade itself so that a refusal
/// keeps its status ([HermesSocketRefused]); `WebSocket.connect` hides it.
Future<WebSocket> connectHermesSocket(Uri uri) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..idleTimeout = const Duration(seconds: 5);
  try {
    final request = await client.openUrl(
      'GET',
      uri.replace(scheme: uri.scheme == 'wss' ? 'https' : 'http'),
    );
    final random = Random.secure();
    final key = base64.encode(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    request.headers
      ..set(HttpHeaders.connectionHeader, 'Upgrade')
      ..set(HttpHeaders.upgradeHeader, 'websocket')
      ..set('sec-websocket-key', key)
      ..set('sec-websocket-version', '13');
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode != HttpStatus.switchingProtocols) {
      await response.drain<void>().catchError((Object _) {});
      throw HermesSocketRefused(response.statusCode);
    }
    final accept = base64.encode(
      crypto.sha1
          .convert(utf8.encode('${key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11'))
          .bytes,
    );
    if (response.headers.value('sec-websocket-accept') != accept) {
      throw const HermesProtocolError('bad WebSocket handshake');
    }
    final socket = await response.detachSocket();
    return WebSocket.fromUpgradedSocket(socket, serverSide: false);
  } finally {
    client.close();
  }
}
