import 'dart:async';

import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

AppDatabase memoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// A settable clock.
class FakeClock {
  FakeClock([DateTime? start]) : now = start ?? DateTime.utc(2026, 12, 14, 9);
  DateTime now;
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

/// Lets queued stream handlers and drift queries finish.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

InboxItemDto item(
  String id, {
  String kind = 'approval',
  String status = 'pending',
  bool answerable = true,
  String botId = 'default',
  String? runId,
  String? sessionId,
  DateTime? expiresAt,
}) => InboxItemDto(
  id: id,
  botId: botId,
  runId: runId,
  sessionId: sessionId,
  kind: kind,
  summary: 'rm -rf build/',
  status: status,
  answerable: answerable,
  expiresAt: expiresAt,
);

/// An in-memory [CompanionGateway]. Every call is logged in [calls] as
/// `name:arg`; [failNext] makes the next calls of a name throw.
class FakeGateway implements CompanionGateway {
  final calls = <String>[];
  final _failures = <String, List<Object>>{};

  CapabilitiesDto capabilities = const CapabilitiesDto(
    apiVersion: 1,
    companionVersion: '1.0.0',
    chatTransport: ChatTransport.chatStream,
    ntfyUrl: 'https://ntfy.example.ts.net:8443',
  );
  List<InboxItemDto> inbox = [];

  /// What `GET /messages` serves; `after` and the page size apply.
  List<BotMessageDto> botMessages = [];
  int messagesPage = 100;
  final runs = <String, RunDto>{};
  final idempotencyKeys = <String>[];

  final runStreams = <String, StreamController<RunStreamEvent>>{};
  final runStreamFrom = <String, int?>{};
  StreamController<CompanionStreamEvent>? eventsCtl;
  int? eventsFrom;

  /// Set before the next `events()`: cancelling that stream waits for it.
  Completer<void>? holdEventsCancel;
  int eventsSubscriptions = 0;
  var _runCounter = 0;

  /// The next calls named [name] throw [errors], one per call, in order.
  void failNext(String name, List<Object> errors) =>
      (_failures[name] ??= []).addAll(errors);

  Future<T> _call<T>(String name, String arg, T Function() ok) async {
    calls.add(arg.isEmpty ? name : '$name:$arg');
    final q = _failures[name];
    if (q != null && q.isNotEmpty) throw q.removeAt(0);
    return ok();
  }

  @override
  Future<CapabilitiesDto> getCapabilities() =>
      _call('capabilities', '', () => capabilities);

  @override
  Future<List<InboxItemDto>> getPendingInbox() =>
      _call('inbox', '', () => List.of(inbox));

  /// What `listSessionTranscript` serves, by session.
  Map<String, List<TranscriptRow>> transcripts = {};

  @override
  Future<List<TranscriptRow>> listSessionTranscript(
    String botId,
    String sessionId, {
    int limit = 100,
  }) => _call(
    'transcript',
    sessionId,
    () => List.of(transcripts[sessionId] ?? const <TranscriptRow>[]),
  );

  /// What `listRoutines` serves; pause and resume change [RoutineDto.state].
  List<RoutineDto> routines = [];

  @override
  Future<List<RoutineDto>> listRoutines(String botId) =>
      _call('routines', botId, () => List.of(routines));

  @override
  Future<RoutineDto> pauseRoutine(String botId, String id) =>
      _call('pauseRoutine', id, () => _setRoutineState(id, 'paused'));

  @override
  Future<RoutineDto> resumeRoutine(String botId, String id) =>
      _call('resumeRoutine', id, () => _setRoutineState(id, 'scheduled'));

  RoutineDto _setRoutineState(String id, String state) {
    final i = routines.indexWhere((r) => r.id == id);
    if (i < 0) throw const RejectedError('not_found', status: 404);
    final r = routines[i];
    return routines[i] = RoutineDto(
      id: r.id,
      name: r.name,
      schedule: r.schedule,
      state: state,
      enabled: state == 'scheduled',
      nextRunAt: r.nextRunAt,
      lastRunAt: r.lastRunAt,
      lastStatus: r.lastStatus,
    );
  }

  /// What `openBotChat` answers, by bot; a bot not listed gets `<bot>-chat`.
  final botChats = <String, String>{};

  @override
  Future<String> openBotChat(String botId) =>
      _call('openBotChat', botId, () => botChats[botId] ?? '$botId-chat');

  @override
  Future<List<BotMessageDto>> listMessages({int after = 0}) =>
      _call('messages', '$after', () {
        final rest = [
          for (final m in botMessages)
            if (m.id > after) m,
        ];
        return rest.take(messagesPage).toList();
      });

  @override
  Future<RunDto> getRun(String botId, String runId) =>
      _call('getRun', runId, () {
        final r = runs[runId];
        if (r == null) throw const RejectedError('not_found', status: 404);
        return r;
      });

  @override
  Stream<RunStreamEvent> runEvents(
    String botId,
    String runId, {
    int? lastEventId,
  }) {
    calls.add('runEvents:$runId@$lastEventId');
    runStreamFrom[runId] = lastEventId;
    return (runStreams[runId] = StreamController<RunStreamEvent>()).stream;
  }

  @override
  Stream<CompanionStreamEvent> events({int? lastSeq}) {
    calls.add('events@$lastSeq');
    eventsFrom = lastSeq;
    eventsSubscriptions++;
    // [holdEventsCancel] makes closing this connection take a while.
    final hold = holdEventsCancel;
    return (eventsCtl = StreamController<CompanionStreamEvent>(
      onCancel: hold == null ? null : () => hold.future,
    )).stream;
  }

  /// The reply of the next chat turn, and the key the companion names it by.
  List<ChatStreamEvent> chatReply = const [];
  String? chatRunKey;

  @override
  Future<ChatTurn> sendChatMessage({
    required String botId,
    required String sessionId,
    required String content,
    required String idempotencyKey,
  }) => _call(
    'message',
    content,
    () => ChatTurn(runKey: chatRunKey, events: Stream.fromIterable(chatReply)),
  );

  List<BotDto> bots = const [BotDto(id: 'default', name: 'Hermes')];
  List<SessionDto> sessions = const [SessionDto(id: 's1')];

  @override
  Future<List<BotDto>> listBots() => _call('bots', '', () => bots);

  @override
  Future<List<SessionDto>> listSessions(String botId) =>
      _call('sessions', botId, () => sessions);

  @override
  Future<SessionDto> createSession(String botId) =>
      _call('createSession', botId, () => const SessionDto(id: 'new'));

  @override
  Future<RunDto> createRun({
    required String botId,
    required String? sessionId,
    required String input,
    required String idempotencyKey,
  }) {
    idempotencyKeys.add(idempotencyKey);
    return _call('run', input, () {
      final run = RunDto(runId: 'run_${++_runCounter}', status: 'running');
      runs[run.runId] = run;
      return run;
    });
  }

  @override
  Future<InboxItemDto> resolve(String itemId, Map<String, Object?> body) =>
      _call('resolve', itemId, () => item(itemId, status: 'resolved'));

  @override
  Future<String?> retryInboxItem(String itemId) =>
      _call('retry', itemId, () => null);

  @override
  Future<void> stopRun(String botId, String runId) =>
      _call('stop', runId, () {});
}
