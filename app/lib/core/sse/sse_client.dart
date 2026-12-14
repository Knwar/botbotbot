import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

import '../network/backoff.dart';
import '../network/failure.dart';
import '../network/interceptors.dart';
import 'sse_parser.dart';

enum SseConnectionState {
  /// A request is on its way.
  connecting,

  /// The stream is open and events flow.
  open,

  /// The connection dropped; waiting to reconnect.
  waiting,

  /// The app is in the background: no socket is held (spec §8).
  paused,

  /// Closed for good (by [SseClient.close], a 204, or a fatal failure).
  closed,
}

/// A server-sent-event stream over dio (spec §8 `core/sse`): the companion's
/// `/events` and a run's `…/v1/runs/{id}/events`.
///
/// - Sends `Last-Event-ID` on every reconnect, from the last `id:` seen (or
///   the one it was created with, e.g. `runs.lastEventId` from Drift).
/// - Drops and reopens a connection that is silent for [heartbeatTimeout]
///   (the companion pings every 15 s).
/// - Reconnects with exponential backoff and jitter, never sooner than the
///   server's `retry:`; after a [Busy] answer it waits for `Retry-After`.
/// - [pause] closes the socket and [resume] reopens it from the last ID: the
///   app calls them on `paused`/`resumed` (see `BackgroundStreamGuard`).
/// - Stops on 204, and on [Unauthorized], [Revoked] or [IncompatibleServer],
///   which it emits as the stream's error before closing.
///
/// The decoded events are raw [SseEvent]s; callers decode `data` into the
/// generated companion_api models.
class SseClient {
  SseClient({
    required this._dio,
    required this.path,
    this.queryParameters,
    this._lastEventId,
    this.heartbeatTimeout = const Duration(seconds: 45),
    Backoff? backoff,
  }) : _backoff =
           backoff ??
           Backoff(
             base: const Duration(seconds: 1),
             cap: const Duration(seconds: 30),
           ) {
    _events = StreamController<SseEvent>(
      onListen: () => unawaited(_run()),
      onCancel: close,
    );
  }

  final Dio _dio;
  final String path;
  final Map<String, dynamic>? queryParameters;
  final Duration heartbeatTimeout;
  final Backoff _backoff;

  late final StreamController<SseEvent> _events;
  final _states = StreamController<SseConnectionState>.broadcast(sync: true);

  String? _lastEventId;
  Duration? _serverRetry;
  SseConnectionState _state = SseConnectionState.connecting;

  bool _closed = false;
  bool _wasOpen = false;
  bool _paused = false;
  Completer<void>? _resumed;
  Completer<void>? _wake;
  Timer? _waitTimer;
  Timer? _heartbeat;
  CancelToken? _cancel;
  StreamSubscription<SseEvent>? _sub;
  Completer<Object?>? _session;

  /// The events. Listening opens the connection; cancelling closes it.
  Stream<SseEvent> get events => _events.stream;

  /// Connection state changes (for "reconnecting…" and offline UI).
  Stream<SseConnectionState> get states => _states.stream;

  SseConnectionState get state => _state;

  /// The resume point: the last `id:` received.
  String? get lastEventId => _lastEventId;

  /// Closes the socket and stops reconnecting until [resume].
  void pause() {
    if (_closed || _paused) return;
    _paused = true;
    _resumed = Completer<void>();
    _dropConnection(_Interrupt.pause);
    _interruptWait();
    _setState(SseConnectionState.paused);
  }

  /// Reconnects at once, from [lastEventId].
  void resume() {
    if (_closed || !_paused) return;
    _paused = false;
    _resumed?.complete();
    _resumed = null;
  }

  /// Closes the stream for good.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _resumed?.complete();
    _dropConnection(_Interrupt.close);
    _interruptWait();
    _setState(SseConnectionState.closed);
    unawaited(_states.close());
    // Not awaited: when called from onCancel there is no listener left.
    if (!_events.isClosed) unawaited(_events.close());
  }

  Future<void> _run() async {
    var attempt = 0;
    while (!_closed) {
      if (_paused) {
        await _resumed?.future;
        attempt = 0;
        continue;
      }
      _wasOpen = false;
      final outcome = await _connectOnce();
      if (_closed) break;
      // A connection that delivered a stream starts the backoff over.
      if (_wasOpen) attempt = 0;
      switch (outcome) {
        case _Opened():
          // The server ended the stream: come back after its retry: delay.
          _setState(SseConnectionState.waiting);
          await _wait(_serverRetry ?? _backoff.ceiling(0));
        case _Stop():
          await close();
          return;
        case _Fatal(:final failure):
          if (!_events.isClosed) _events.addError(failure);
          await close();
          return;
        case _Interrupted(reason: _Interrupt.pause || _Interrupt.close):
          continue;
        case _Interrupted(reason: _Interrupt.heartbeat):
          continue; // Reconnect at once from the last ID.
        case _Retry(:final after):
          _setState(SseConnectionState.waiting);
          await _wait(after ?? _delay(attempt));
          attempt++;
      }
    }
  }

  Duration _delay(int attempt) {
    final backoff = _backoff.delay(attempt);
    final server = _serverRetry ?? Duration.zero;
    return Duration(
      microseconds: max(backoff.inMicroseconds, server.inMicroseconds),
    );
  }

  /// One connection: returns how it ended. An [_Opened] outcome means it was
  /// open and then ended normally; the caller reconnects after the server's
  /// `retry:` (or the base backoff).
  Future<_Outcome> _connectOnce() async {
    _setState(SseConnectionState.connecting);
    final cancel = _cancel = CancelToken();
    final Response<ResponseBody> response;
    try {
      response = await _dio.get<ResponseBody>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          // The heartbeat timer below watches the body; dio's own per-chunk
          // timeout would race it.
          receiveTimeout: Duration.zero,
          headers: {
            'Accept': 'text/event-stream',
            'Cache-Control': 'no-cache',
            'Last-Event-ID': ?_lastEventId,
          },
          extra: {NetExtra.noRetry: true},
        ),
      );
    } on DioException catch (e) {
      if (cancel.isCancelled) return _Interrupted(_interruptOf(cancel));
      final failure = await _failureOf(e);
      if (cancel.isCancelled) return _Interrupted(_interruptOf(cancel));
      return _classify(failure);
    }
    if (cancel.isCancelled) return _Interrupted(_interruptOf(cancel));

    final body = response.data;
    if (response.statusCode == 204 || body == null) return const _Stop();
    final type = response.headers.value(Headers.contentTypeHeader) ?? '';
    if (!type.toLowerCase().startsWith('text/event-stream')) {
      unawaited(body.stream.listen(null).cancel());
      return _classify(
        Unknown(statusCode: response.statusCode, detail: 'content-type $type'),
      );
    }

    _setState(SseConnectionState.open);
    _wasOpen = true;
    final session = _session = Completer<Object?>();
    final parser = SseParser(
      lastEventId: _lastEventId,
      onRetry: (r) => _serverRetry = r,
    );
    _armHeartbeat();
    _sub = parser
        .bind(
          body.stream.map((chunk) {
            _armHeartbeat();
            return chunk;
          }),
        )
        .listen(
          (event) {
            _lastEventId = event.id;
            if (!_events.isClosed) _events.add(event);
          },
          onError: (Object e) {
            if (!session.isCompleted) session.complete(e);
          },
          onDone: () {
            if (!session.isCompleted) session.complete(null);
          },
          cancelOnError: true,
        );
    final ended = await session.future;
    _heartbeat?.cancel();
    _sub = null;
    // Keep an id: seen after the last dispatched event.
    _lastEventId = parser.lastEventId ?? _lastEventId;
    if (ended is _Interrupt) return _Interrupted(ended);
    if (ended == null) return const _Opened();
    // A dropped socket mid-stream.
    return _Retry(null);
  }

  /// With a stream response type, an error response's problem+json body is
  /// still a byte stream: read it (bounded) so its `code` counts.
  Future<Failure> _failureOf(DioException e) async {
    final response = e.response;
    final data = response?.data;
    if (response == null || data is! ResponseBody) return Failure.from(e);
    // Stop as soon as the bytes so far decode (a problem body is one small
    // JSON object), at 64 KiB, or after 5 s; an unreadable body leaves the
    // status and headers to decide.
    Object? problem;
    final bytes = <int>[];
    final finished = Completer<void>();
    void finish([Object? _]) {
      if (!finished.isCompleted) finished.complete();
    }

    final timer = Timer(const Duration(seconds: 5), finish);
    final sub = data.stream.listen(
      (chunk) {
        bytes.addAll(chunk);
        problem = _tryJson(bytes);
        if (problem != null || bytes.length > 64 * 1024) finish();
      },
      onError: finish,
      onDone: finish,
      cancelOnError: true,
    );
    await finished.future;
    timer.cancel();
    unawaited(sub.cancel());
    return failureFromResponse(
      statusCode: response.statusCode ?? 0,
      headers: response.headers,
      body: problem,
    );
  }

  static Object? _tryJson(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
  }

  _Outcome _classify(Failure failure) => switch (failure) {
    Unauthorized() || Revoked() || IncompatibleServer() => _Fatal(failure),
    Busy(:final retryAfter) => _Retry(retryAfter),
    _ => const _Retry(null),
  };

  _Interrupt _interruptOf(CancelToken token) =>
      token.cancelError?.error is _Interrupt
      ? token.cancelError!.error! as _Interrupt
      : _Interrupt.close;

  void _armHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = Timer(
      heartbeatTimeout,
      () => _dropConnection(_Interrupt.heartbeat),
    );
  }

  void _dropConnection(_Interrupt reason) {
    _heartbeat?.cancel();
    _cancel?.cancel(reason);
    final sub = _sub;
    _sub = null;
    if (sub != null) unawaited(sub.cancel());
    final session = _session;
    if (session != null && !session.isCompleted) session.complete(reason);
  }

  Future<void> _wait(Duration d) {
    final wake = _wake = Completer<void>();
    _waitTimer = Timer(d, () {
      if (!wake.isCompleted) wake.complete();
    });
    return wake.future;
  }

  void _interruptWait() {
    _waitTimer?.cancel();
    final wake = _wake;
    if (wake != null && !wake.isCompleted) wake.complete();
  }

  void _setState(SseConnectionState s) {
    if (_state == s || (_state == SseConnectionState.closed)) return;
    _state = s;
    if (!_states.isClosed) _states.add(s);
  }
}

enum _Interrupt { heartbeat, pause, close }

sealed class _Outcome {
  const _Outcome();
}

final class _Opened extends _Outcome {
  const _Opened();
}

final class _Stop extends _Outcome {
  const _Stop();
}

final class _Fatal extends _Outcome {
  const _Fatal(this.failure);
  final Failure failure;
}

final class _Interrupted extends _Outcome {
  const _Interrupted(this.reason);
  final _Interrupt reason;
}

final class _Retry extends _Outcome {
  const _Retry(this.after);
  final Duration? after;
}
