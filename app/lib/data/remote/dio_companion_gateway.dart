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
import 'management.dart' show manage;

/// [CompanionGateway] over the app's dio stack (`createCompanionDio`): the
/// generated client where companion.v1.yaml describes the call, plain dio and
/// `core/sse` where it does not yet.
///
/// Every error is a [Failure] (from the interceptors or [SseClient]) and is
/// mapped here to the [RemoteError] the data layer understands.
///
/// PROVISIONAL wire shapes (the inbox calls use the generated client; the
/// rest are not generated), until the contract test records real streams (spec §4, §5, §6):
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
      hermesUnavailable: {
        for (final f in c.features.hermes ?? const <HermesFeature>[])
          if (!f.available) f.id.value: f.reason ?? '',
      },
    );
  });

  @override
  Future<List<Device>> listDevices() => _guard(_api.listDevices);

  @override
  Future<void> revokeDevice(String id) =>
      _guard(() => _api.revokeDevice(id: id));

  /// `GET /bots` (needs a paired device token, like `/capabilities`).
  @override
  Future<List<BotDto>> listBots() => _guard(() async {
    final bots = await _api.listBots();
    return [
      for (final b in bots)
        BotDto(id: b.id, name: b.displayName, color: b.color),
    ];
  });

  // ---------------------------------------------------------------------------
  // Plain dio

  @override
  Future<List<InboxItemDto>> getPendingInbox() => _guard(() async {
    final items = await _api.listInbox(status: ListInboxStatus.pending);
    return [for (final i in items) inboxItemFromApi(i)];
  });

  @override
  Future<String> openBotChat(String botId) =>
      _guard(() async => (await _api.openBotChat(id: botId)).sessionId);

  @override
  Future<List<BotMessageDto>> listMessages({int after = 0}) => _guard(() async {
    final list = await _api.listMessages(after: after);
    return [
      for (final m in list)
        BotMessageDto(
          id: m.id,
          botId: m.botId,
          text: m.text,
          createdAt: m.createdAt,
        ),
    ];
  });

  @override
  Future<RunDto> getRun(String botId, String runId) => _guard(() async {
    final r = await _dio.get<Map<String, Object?>>(
      _hermes(botId, 'v1/runs/${Uri.encodeComponent(runId)}'),
    );
    return runFromHermes(r.data ?? const {}, fallbackId: runId);
  });

  @override
  Future<List<TranscriptRow>> listSessionTranscript(
    String botId,
    String sessionId, {
    int limit = 100,
  }) => _guard(() async {
    final r = await _dio.get<Object?>(
      _hermes(botId, 'api/sessions/${Uri.encodeComponent(sessionId)}/messages'),
      queryParameters: {'order': 'latest', 'limit': '$limit'},
    );
    return TranscriptRow.listFromJson(r.data);
  });

  // PROVISIONAL: Hermes passes sessions through, in a shape the contract test
  // has not recorded yet. A list, or an object holding one under `sessions`,
  // `items` or `data`; each with `id` (or `session_id`) and `title`.
  @override
  Future<List<SessionDto>> listSessions(String botId) => _guard(() async {
    // Chat sessions only: Hermes lists every scheduled task run as a session
    // too (`source: cron`), which would bury the side chats.
    final r = await _dio.get<Object?>(
      _hermes(botId, 'api/sessions'),
      queryParameters: {'source': 'api_server', 'limit': '100'},
    );
    return sessionsFromJson(r.data);
  });

  @override
  Future<SessionDto> createSession(String botId) => _guard(() async {
    final r = await _dio.post<Object?>(
      _hermes(botId, 'api/sessions'),
      data: const <String, Object?>{},
    );
    final m = _map(r.data);
    final s = sessionFromJson(m['session'] is Map ? _map(m['session']) : m);
    if (s == null) throw const TransientError('session_without_id');
    return s;
  });

  @override
  Future<ChatTurn> sendChatMessage({
    required String botId,
    required String sessionId,
    required String content,
    required String idempotencyKey,
    List<String> images = const [],
  }) => _guard(() async {
    final r = await _dio.post<ResponseBody>(
      _hermes(
        botId,
        'api/sessions/${Uri.encodeComponent(sessionId)}/chat/stream',
      ),
      data: {'message': messageContent(content, images)},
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
    final body = r.data;
    return ChatTurn(
      runKey: r.headers.value('x-companion-run-id'),
      events: body == null
          ? const Stream.empty()
          : SseParser()
                .bind(body.stream)
                .map(chatEventFrom)
                .where((e) => e != null)
                .cast<ChatStreamEvent>(),
    );
  });

  @override
  Future<RunDto> createRun({
    required String botId,
    required String? sessionId,
    required String input,
    required String idempotencyKey,
    List<String> images = const [],
  }) => _guard(() async {
    final r = await _dio.post<Map<String, Object?>>(
      _hermes(botId, 'v1/runs'),
      data: {
        'input': images.isEmpty
            ? input
            : [
                {'role': 'user', 'content': messageContent(input, images)},
              ],
      },
      options: Options(
        headers: {'X-Hermes-Session-Id': ?sessionId},
        extra: {NetExtra.idempotencyKey: idempotencyKey},
      ),
    );
    return runFromHermes(r.data ?? const {});
  });

  @override
  Future<String> uploadFile(
    String botId, {
    required String name,
    required List<int> bytes,
  }) => _guard(() async {
    final f = await _api.uploadBotFile(
      id: botId,
      body: FileUpload(name: name, data: base64Encode(bytes)),
      options: Options(
        sendTimeout: const Duration(minutes: 5),
        receiveTimeout: const Duration(minutes: 3),
      ),
    );
    return f.path;
  });

  @override
  Future<InboxItemDto> resolve(String itemId, Map<String, Object?> body) =>
      _guard(() async {
        final item = await _api.resolveInboxItem(
          id: itemId,
          body: ResolveRequest.fromJson(body),
          options: Options(receiveTimeout: const Duration(seconds: 15)),
        );
        return inboxItemFromApi(item);
      });

  @override
  Future<String?> retryInboxItem(String itemId) =>
      _guard(() async => (await _api.retryInboxItem(id: itemId)).runId);

  @override
  Future<void> stopRun(String botId, String runId) => _guard(() async {
    await _dio.post<void>(
      _hermes(botId, 'v1/runs/${Uri.encodeComponent(runId)}/stop'),
      // Stop is idempotent: a key lets the retry interceptor resend it.
      options: Options(extra: {NetExtra.idempotencyKey: 'stop:$runId'}),
    );
  });

  @override
  Future<void> steerRun(String botId, String runId, String text) =>
      _guard(() async {
        await _dio.post<void>(
          _hermes(botId, 'v1/runs/${Uri.encodeComponent(runId)}/steer'),
          data: {'input': text},
          // Not idempotent: Hermes would add the text twice.
          options: Options(extra: {NetExtra.noRetry: true}),
        );
      });

  @override
  Future<SessionDto> updateSession(
    String botId,
    String sessionId, {
    String? title,
    bool? pinned,
    bool? archived,
  }) => _guard(() async {
    final r = await _dio.patch<Object?>(
      _hermes(botId, 'api/sessions/${Uri.encodeComponent(sessionId)}'),
      data: {'title': ?title, 'pinned': ?pinned, 'archived': ?archived},
    );
    final m = _map(r.data);
    return sessionFromJson(m['session'] is Map ? _map(m['session']) : m) ??
        SessionDto(id: sessionId, title: title);
  });

  @override
  Future<void> deleteSession(String botId, String sessionId) =>
      _guard(() async {
        await _dio.delete<void>(
          _hermes(botId, 'api/sessions/${Uri.encodeComponent(sessionId)}'),
        );
      });

  @override
  Future<List<SessionDto>> listArchivedSessions(String botId) =>
      // A management route: `dashboard_not_configured` stays a refusal.
      manage(() async {
        final list = await _api.listArchivedSessions(id: botId);
        return [
          for (final s in list.sessions)
            SessionDto(
              id: s.id,
              title: s.title,
              archived: true,
              lastActive: s.lastActive,
            ),
        ];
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
    // A call the app does not answer from Hermes yet: retrying cannot help.
    Unknown(code: 'not_moved_yet', :final detail) => RejectedError(
      'not_moved_yet',
      status: 501,
      detail: detail,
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

/// A generated [InboxItem] as our [InboxItemDto].
InboxItemDto inboxItemFromApi(InboxItem i) => InboxItemDto(
  id: i.id,
  botId: i.botId,
  runId: i.runId,
  sessionId: i.sessionId,
  promptId: i.promptId,
  kind: i.kind.value,
  summary: i.summary,
  payload: i.payload,
  risk: i.risk.value,
  status: i.status.value,
  answerable: i.answerable,
  expiresAt: i.expiresAt,
  resolution: i.resolution,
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

/// A list of sessions from Hermes's (provisional) answer.
List<SessionDto> sessionsFromJson(Object? body) {
  final list = body is List
      ? body
      : body is Map
      ? (body['sessions'] ?? body['items'] ?? body['data'])
      : null;
  return [
    if (list is List)
      for (final j in list) ?sessionFromJson(_map(j)),
  ];
}

SessionDto? sessionFromJson(Map<String, Object?> j) {
  final id = j['id'] ?? j['session_id'] ?? j['sessionId'];
  return id is String && id.isNotEmpty
      ? SessionDto(
          id: id,
          title: j['title'] as String?,
          pinned: j['pinned'] == true,
          archived: j['archived'] == true,
          lastActive: _time(j['last_active'] ?? j['started_at']),
        )
      : null;
}

/// One chat-stream event, or null for one the chat does not show.
/// A chat message as Hermes takes it: the text alone, or with [images]
/// (`data:` URLs) OpenAI-style parts (`text` first, when there is any).
Object messageContent(String text, List<String> images) => images.isEmpty
    ? text
    : [
        if (text.trim().isNotEmpty) {'type': 'text', 'text': text},
        for (final url in images)
          {
            'type': 'image_url',
            'image_url': {'url': url},
          },
      ];

ChatStreamEvent? chatEventFrom(SseEvent e) {
  final data = _json(e.data);
  switch (e.event) {
    // Hermes's chat/stream sends `assistant.delta`; `message.delta` is the
    // run stream's name for the same thing.
    case 'assistant.delta' || 'message.delta':
      final t = data['delta'] ?? data['text'] ?? data['content'];
      return t is String && t.isNotEmpty ? ChatTextDelta(t) : null;
    case 'tool.started' || 'tool.completed' || 'tool.failed':
      // Hermes 1.0.3 names the tool `tool_name`; the rest are older names.
      final label =
          data['tool_name'] ??
          data['label'] ??
          data['tool'] ??
          data['name'] ??
          'tool';
      final preview = data['preview'];
      final args = data['args'];
      return ChatToolEvent(
        started: e.event == 'tool.started',
        label: label.toString(),
        ok:
            e.event != 'tool.failed' &&
            data['ok'] != false &&
            data['error'] != true,
        preview: preview is String && preview.trim().isNotEmpty
            ? preview.trim()
            : null,
        args: args is Map && args.isNotEmpty ? jsonEncode(args) : null,
      );
    case 'tool.progress':
      // Reasoning arrives as progress of the pseudo-tool `_thinking`.
      final text = data['delta'];
      return data['tool_name'] == '_thinking' &&
              text is String &&
              text.trim().isNotEmpty
          ? ChatThinking(text.trim())
          : null;
    case 'run.completed':
      return ChatDone(
        reasoning: reasoningOf(data['messages']),
        tools: toolResultsOf(data['messages']),
      );
    case 'run.cancelled' || 'run.stopped':
      return const ChatDone(stopped: true);
    case 'run.failed' || 'error':
      return const ChatDone(failed: true);
  }
  return null;
}

/// The full reasoning of each assistant message in a turn transcript.
List<String> reasoningOf(Object? messages) => [
  if (messages is List)
    for (final m in messages)
      if (m is Map && m['role'] == 'assistant')
        if ((m['reasoning'] ?? m['reasoning_content']) case final String r
            when r.trim().isNotEmpty)
          r.trim(),
];

/// Each tool's call and answer in a turn transcript, in order: the `tool`
/// rows, with the arguments of the call each answers.
List<ToolResult> toolResultsOf(Object? messages) {
  if (messages is! List) return const [];
  final rows = [
    for (final m in messages) ?TranscriptRow.fromJson(_withTime(m)),
  ];
  final calls = {
    for (final r in rows)
      for (final c in r.toolCalls)
        if (c.id != null) c.id!: c,
  };
  return [
    for (final r in rows)
      if (r.role == 'tool')
        if ((r.toolName ?? calls[r.toolCallId]?.name) case final name?)
          (
            name: name,
            args: calls[r.toolCallId]?.arguments,
            output: r.content.isEmpty ? null : r.content,
          ),
  ];
}

/// A turn-transcript message as a [TranscriptRow] reads it (these carry no
/// timestamp of their own).
Object? _withTime(Object? m) =>
    m is Map && m['timestamp'] is! num ? {...m, 'timestamp': 0} : m;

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
