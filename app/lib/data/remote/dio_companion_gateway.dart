import 'dart:async';
import 'dart:convert';

import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';

import '../../core/network/backoff.dart';
import '../../core/network/failure.dart';
import '../../core/network/interceptors.dart';
import '../../core/sse/background_stream_guard.dart';
import '../../core/sse/sse_client.dart';
import '../../core/sse/sse_parser.dart';
import 'companion_gateway.dart';
import 'device_directory.dart';

/// [CompanionGateway] over the app's dio stack (`createCompanionDio`): the
/// generated client where companion.v1.yaml describes the call, plain dio and
/// `core/sse` where it does not yet.
///
/// Every error is a [Failure] (from the interceptors or [SseClient]) and is
/// mapped here to the [RemoteError] the data layer understands.
///
/// PROVISIONAL wire shapes, until companion.v1.yaml describes them and the
/// contract test records real streams (spec §4, §5, §6):
/// - `GET /inbox?status=pending` returns a JSON array of items in camelCase
///   (`id, botId, runId, kind, summary, payload, risk, status, answerable,
///   expiresAt, resolution`); `POST /inbox/{id}/resolve` returns the item.
/// - `/events`: `id:` is the seq, `event:` the kind, `data:` the payload
///   object; `event: reset` has no data that matters.
/// - A run stream: `id:` is the per-run seq, `event:` the Hermes event name,
///   `data:` its JSON; `event: snapshot` carries `{run, stepsTruncated}`.
/// - Hermes run bodies (`GET`/`POST v1/runs`) are read for `id` (or `run_id`)
///   and `status`, mapped as `companion/src/runs/events.ts` does.
class DioCompanionGateway implements CompanionGateway, DeviceDirectory {
  DioCompanionGateway(
    this._dio, {
    this._sseBackoff,
    Duration? heartbeat,
    this._streamGuard,
  }) : _api = CompanionApi(_dio).api,
       _heartbeat = heartbeat ?? const Duration(seconds: 45);

  final Dio _dio;
  final ApiClient _api;
  final Backoff? _sseBackoff;
  final Duration _heartbeat;

  /// Pauses every stream this gateway opens when the app goes to `paused`
  /// and reopens it (with `Last-Event-ID`) on `resumed` (spec §8).
  final BackgroundStreamGuard? _streamGuard;

  static String _hermes(String botId, String path) =>
      '/bots/${Uri.encodeComponent(botId)}/hermes/$path';

  // ---------------------------------------------------------------------------
  // Generated client

  @override
  Future<CapabilitiesDto> getCapabilities() => _guard(() async {
    final c = await _api.getCapabilities();
    return CapabilitiesDto(
      apiVersion: c.apiVersion.value,
      companionVersion: c.companionVersion,
      chatTransport: c.features.chatTransport.value,
      ntfyUrl: c.features.ntfyUrl,
      minAppVersion: c.minAppVersion,
      runs: c.features.runs,
      approvals: c.features.approvals,
      clarify: c.features.clarify,
    );
  });

  @override
  Future<List<Device>> listDevices() => _guard(_api.listDevices);

  @override
  Future<void> revokeDevice(String id) =>
      _guard(() => _api.revokeDevice(id: id));

  /// `GET /bots` (needs a paired device token, like `/capabilities`).
  Future<List<Bot>> listBots() => _guard(_api.listBots);

  // ---------------------------------------------------------------------------
  // Plain dio

  @override
  Future<List<InboxItemDto>> getPendingInbox() => _guard(() async {
    final r = await _dio.get<List<Object?>>(
      '/inbox',
      queryParameters: {'status': 'pending'},
    );
    return [for (final i in r.data ?? const []) inboxItemFromJson(_map(i))];
  });

  @override
  Future<RunDto> getRun(String botId, String runId) => _guard(() async {
    final r = await _dio.get<Map<String, Object?>>(
      _hermes(botId, 'v1/runs/${Uri.encodeComponent(runId)}'),
    );
    return runFromHermes(r.data ?? const {}, fallbackId: runId);
  });

  @override
  Future<void> sendChatMessage({
    required String botId,
    required String sessionId,
    required String content,
    required String idempotencyKey,
  }) => _guard(() async {
    final r = await _dio.post<ResponseBody>(
      _hermes(
        botId,
        'api/sessions/${Uri.encodeComponent(sessionId)}/chat/stream',
      ),
      data: {'message': content},
      options: Options(
        responseType: ResponseType.stream,
        receiveTimeout: Duration.zero,
        headers: {'Accept': 'text/event-stream'},
        // A turn is not de-duplicated by the companion: the outbox retries.
        extra: {
          NetExtra.idempotencyKey: idempotencyKey,
          NetExtra.noRetry: true,
        },
      ),
    );
    // Accepted. The reply is the chat feature's to render; the companion
    // drains the upstream on its own, so the body only needs reading off.
    unawaited(r.data?.stream.drain<void>().catchError((Object _) {}));
  });

  @override
  Future<RunDto> createRun({
    required String botId,
    required String? sessionId,
    required String input,
    required String idempotencyKey,
  }) => _guard(() async {
    final r = await _dio.post<Map<String, Object?>>(
      _hermes(botId, 'v1/runs'),
      data: {'input': input},
      options: Options(
        headers: {'X-Hermes-Session-Id': ?sessionId},
        extra: {NetExtra.idempotencyKey: idempotencyKey},
      ),
    );
    return runFromHermes(r.data ?? const {});
  });

  @override
  Future<InboxItemDto> resolve(String itemId, Map<String, Object?> body) =>
      _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/inbox/${Uri.encodeComponent(itemId)}/resolve',
          data: body,
          options: Options(receiveTimeout: const Duration(seconds: 15)),
        );
        return inboxItemFromJson(r.data ?? const {});
      });

  @override
  Future<String?> retryInboxItem(String itemId) => _guard(() async {
    final r = await _dio.post<Map<String, Object?>>(
      '/inbox/${Uri.encodeComponent(itemId)}/retry',
    );
    return r.data?['runId'] as String?;
  });

  @override
  Future<void> stopRun(String botId, String runId) => _guard(() async {
    await _dio.post<void>(
      _hermes(botId, 'v1/runs/${Uri.encodeComponent(runId)}/stop'),
      // Stop is idempotent: a key lets the retry interceptor resend it.
      options: Options(extra: {NetExtra.idempotencyKey: 'stop:$runId'}),
    );
  });

  // ---------------------------------------------------------------------------
  // Streams

  @override
  Stream<RunStreamEvent> runEvents(
    String botId,
    String runId, {
    int? lastEventId,
  }) => _sse(
    _hermes(botId, 'v1/runs/${Uri.encodeComponent(runId)}/events'),
    lastEventId,
    (e) => runStreamEventFrom(e, runId),
  );

  @override
  Stream<CompanionStreamEvent> events({int? lastSeq}) =>
      _sse('/events', lastSeq, companionEventFrom);

  Stream<T> _sse<T>(String path, int? from, T? Function(SseEvent) decode) {
    final client = SseClient(
      dio: _dio,
      path: path,
      lastEventId: from?.toString(),
      heartbeatTimeout: _heartbeat,
      backoff: _sseBackoff,
    );
    _streamGuard?.register(client);
    return client.events.transform(
      StreamTransformer<SseEvent, T>.fromHandlers(
        handleData: (e, sink) {
          final decoded = decode(e);
          if (decoded != null) sink.add(decoded);
        },
        handleError: (e, st, sink) => sink.addError(remoteErrorOf(e), st),
      ),
    );
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw remoteErrorOf(e);
    } on Failure catch (f) {
      throw remoteErrorOf(f);
    }
  }
}

/// The wait for a 429 that gave no `Retry-After`.
const defaultBusyWait = Duration(seconds: 5);

/// Maps a [Failure] (or anything [Failure.from] reads) to a [RemoteError].
RemoteError remoteErrorOf(Object error) {
  if (error is RemoteError) return error;
  return switch (Failure.from(error)) {
    Offline() => const OfflineError(),
    Busy(:final retryAfter) => BusyError(retryAfter ?? defaultBusyWait),
    Revoked() => const AuthError(revoked: true),
    Unauthorized() => const AuthError(),
    AlreadyResolved(:final code) => RejectedError(
      code ?? 'already_resolved',
      status: 409,
    ),
    Expired(:final code) => RejectedError(code ?? 'expired', status: 410),
    Unanswerable(:final code) => RejectedError(
      code ?? 'unanswerable',
      status: 422,
    ),
    IncompatibleServer(:final code) => RejectedError(
      code ?? 'incompatible_server',
    ),
    ServerUnavailable(:final code, :final statusCode) => TransientError(
      code ?? 'http_$statusCode',
    ),
    Unknown(:final statusCode, :final code, :final detail) =>
      statusCode != null && statusCode >= 400 && statusCode < 500
          ? RejectedError(code ?? 'http_$statusCode', status: statusCode)
          : TransientError(code ?? detail),
  };
}

// -----------------------------------------------------------------------------
// Decoding (provisional shapes: see [DioCompanionGateway])

Map<String, Object?> _map(Object? o) =>
    o is Map ? o.cast<String, Object?>() : const {};

Map<String, Object?> _json(String data) {
  try {
    return _map(jsonDecode(data));
  } on FormatException {
    return {'text': data};
  }
}

DateTime? _time(Object? v) => v is String
    ? DateTime.tryParse(v)
    : v is num
    ? DateTime.fromMillisecondsSinceEpoch((v * 1000).round(), isUtc: true)
    : null;

InboxItemDto inboxItemFromJson(Map<String, Object?> j) => InboxItemDto(
  id: j['id']! as String,
  botId: j['botId'] as String? ?? 'default',
  runId: j['runId'] as String?,
  kind: j['kind']! as String,
  summary: j['summary'] as String? ?? '',
  payload: _map(j['payload']),
  risk: j['risk'] as String? ?? 'low',
  status: j['status']! as String,
  answerable: j['answerable'] as bool? ?? true,
  expiresAt: _time(j['expiresAt']),
  resolution: j['resolution'] is Map ? _map(j['resolution']) : null,
);

/// A Hermes run body as our [RunDto].
RunDto runFromHermes(Map<String, Object?> j, {String? fallbackId}) => RunDto(
  runId: (j['id'] ?? j['run_id'] ?? j['runId'] ?? fallbackId)! as String,
  status: runStatusFromHermes(j['status']),
  title: j['title'] as String?,
  startedAt: _time(j['startedAt'] ?? j['started_at'] ?? j['created_at']),
  endedAt: _time(j['endedAt'] ?? j['ended_at'] ?? j['completed_at']),
);

/// Hermes's run `status` as ours (§3). Provisional, the same table as
/// `companion/src/runs/events.ts` `statusFromHermes`; unknown values count
/// as running so reconcile keeps following the run.
String runStatusFromHermes(Object? status) => switch (status) {
  'waiting' || 'requires_action' || 'awaiting_approval' => 'waiting',
  'completed' || 'succeeded' => 'completed',
  'failed' || 'error' => 'failed',
  'cancelled' || 'canceled' || 'stopped' => 'stopped',
  'lost' => 'lost',
  _ => 'running',
};

/// One run-stream event, or null for one without a usable `id:`.
RunStreamEvent? runStreamEventFrom(SseEvent e, String runId) {
  final id = int.tryParse(e.id ?? '');
  if (id == null) return null;
  final data = _json(e.data);
  if (e.event == 'snapshot') {
    return RunSnapshot(
      id,
      run: runFromHermes(_map(data['run']), fallbackId: runId),
      stepsTruncated: data['stepsTruncated'] as bool? ?? true,
    );
  }
  return RunEventMessage(id, event: e.event, data: data);
}

/// One `/events` event, or null for one without a usable seq.
CompanionStreamEvent? companionEventFrom(SseEvent e) {
  if (e.event == 'reset') return const CompanionReset();
  final seq = int.tryParse(e.id ?? '');
  if (seq == null) return null;
  return CompanionEventMessage(seq: seq, kind: e.event, payload: _json(e.data));
}
