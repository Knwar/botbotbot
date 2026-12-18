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

  /// Set before a send: the next turn's reply streams from it instead of
  /// [chatReply], so a test decides when it ends.
  StreamController<ChatStreamEvent>? chatReplyCtl;

  @override
  Future<ChatTurn> sendChatMessage({
    required String botId,
    required String sessionId,
    required String content,
    required String idempotencyKey,
    List<String> images = const [],
  }) => _call('message', content, () {
    sentImages.add(images);
    final held = chatReplyCtl;
    chatReplyCtl = null;
    return ChatTurn(
      runKey: chatRunKey,
      events: held?.stream ?? Stream.fromIterable(chatReply),
    );
  });

  /// The images of each message or run sent, in order.
  final sentImages = <List<String>>[];

  /// Files uploaded (`name` and size), and the path each got.
  final uploads = <({String name, int size})>[];

  @override
  Future<String> uploadFile(
    String botId, {
    required String name,
    required List<int> bytes,
  }) => _call('upload', name, () {
    uploads.add((name: name, size: bytes.length));
    return '/opt/data/uploads/web-00000000000000${uploads.length.toString().padLeft(2, '0')}-$name';
  });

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
    List<String> images = const [],
  }) {
    idempotencyKeys.add(idempotencyKey);
    sentImages.add(images);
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

  @override
  Future<void> steerRun(String botId, String runId, String text) =>
      _call('steer', '$runId:$text', () {});

  /// Applies the change to [sessions] and [archivedSessions], as Hermes
  /// would: an archived chat leaves the list and shows up in Archived.
  @override
  Future<SessionDto> updateSession(
    String botId,
    String sessionId, {
    String? title,
    bool? pinned,
    bool? archived,
  }) => _call(
    'updateSession',
    [
      sessionId,
      if (title != null) 'title=$title',
      if (pinned != null) 'pinned=$pinned',
      if (archived != null) 'archived=$archived',
    ].join(','),
    () {
      final old = [
        ...sessions,
        ...archivedSessions,
      ].where((s) => s.id == sessionId).firstOrNull;
      final next = SessionDto(
        id: sessionId,
        title: title ?? old?.title,
        pinned: pinned ?? old?.pinned ?? false,
        archived: archived ?? old?.archived ?? false,
        lastActive: old?.lastActive,
      );
      if (old != null) {
        sessions = [
          for (final s in sessions)
            if (s.id != sessionId) s,
        ];
        archivedSessions = [
          for (final s in archivedSessions)
            if (s.id != sessionId) s,
        ];
        if (next.archived) {
          archivedSessions = [next, ...archivedSessions];
        } else {
          sessions = [next, ...sessions];
        }
      }
      return next;
    },
  );

  @override
  Future<void> deleteSession(String botId, String sessionId) =>
      _call('deleteSession', sessionId, () {
        sessions = [
          for (final s in sessions)
            if (s.id != sessionId) s,
        ];
        archivedSessions = [
          for (final s in archivedSessions)
            if (s.id != sessionId) s,
        ];
      });

  /// What `listArchivedSessions` serves.
  List<SessionDto> archivedSessions = const [];

  @override
  Future<List<SessionDto>> listArchivedSessions(String botId) =>
      _call('archived', botId, () => archivedSessions);
}
