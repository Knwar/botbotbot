// The small interface the data layer needs from the network (spec §8).
//
// `core/` (networking and SSE, card A3) implements [CompanionGateway] over dio
// and the generated client, and maps its `Failure` to [RemoteError]. The data
// layer depends only on this file, so it can be tested with a fake.
//
// The DTOs below are stand-ins: companion.v1.yaml does not describe
// Capabilities, InboxItem, Run or CompanionEvent yet. When the generated
// models exist, the gateway can convert from them (or these can be replaced).

import 'transcript_dto.dart';

export 'transcript_dto.dart';

/// What went wrong with a call, as far as the outbox and sync engine care.
sealed class RemoteError implements Exception {
  const RemoteError();
}

/// No connection. Nothing is retried until the engine is told it is online.
final class OfflineError extends RemoteError {
  const OfflineError();
}

/// 429, or 503 with `Retry-After` (`Failure.Busy`).
final class BusyError extends RemoteError {
  const BusyError(this.retryAfter);
  final Duration retryAfter;
}

/// A failure worth retrying with backoff: 502, 503 without `Retry-After`,
/// timeouts, unknown 5xx.
final class TransientError extends RemoteError {
  const TransientError([this.detail]);
  final String? detail;
}

/// 401 `unauthorized` or `device_revoked`: stop everything, back to pairing.
final class AuthError extends RemoteError {
  const AuthError({this.revoked = false});
  final bool revoked;
}

/// A refusal that retrying cannot change. [code] is the problem+json `code`
/// (`already_resolved`, `expired`, `unanswerable`, `use_runs`, ...).
final class RejectedError extends RemoteError {
  const RejectedError(this.code, {this.status, this.detail});
  final String code;
  final int? status;

  /// The problem's `detail`, when the server gave one (management routes say
  /// what was wrong, e.g. which config line).
  final String? detail;
}

/// `chatTransport` values (§5).
abstract final class ChatTransport {
  static const chatStream = 'chat_stream';
  static const runs = 'runs';
  static const chatStreamDegraded = 'chat_stream_degraded';
}

class CapabilitiesDto {
  const CapabilitiesDto({
    required this.apiVersion,
    required this.companionVersion,
    required this.chatTransport,
    this.ntfyUrl,
    this.minAppVersion,
    this.runs = true,
    this.approvals = true,
    this.clarify = true,
    this.hermesUnavailable = const {},
  });

  final int apiVersion;
  final String companionVersion;
  final String chatTransport;
  final String? ntfyUrl;

  /// The oldest app version the server supports (`x.y.z`).
  final String? minAppVersion;

  /// `features.runs` / `approvals` / `clarify`: what the app may offer.
  final bool runs;
  final bool approvals;
  final bool clarify;

  /// `features.hermes`: what the Hermes behind the server lacks, by feature
  /// id (`tasks`, `local_models`, ...), with the server's reason.
  final Map<String, String> hermesUnavailable;
}

/// A message a bot sent on its own, such as a scheduled job's result
/// (`GET /messages`). The app shows it in the bot's main thread.
class BotMessageDto {
  const BotMessageDto({
    required this.id,
    required this.botId,
    required this.text,
    required this.createdAt,
  });

  /// Increasing; the cursor for the next `GET /messages?after=`.
  final int id;
  final String botId;
  final String text;
  final DateTime createdAt;
}

class InboxItemDto {
  const InboxItemDto({
    required this.id,
    required this.botId,
    required this.kind,
    required this.summary,
    required this.status,
    required this.answerable,
    this.runId,
    this.sessionId,
    this.promptId,
    this.payload = const {},
    this.risk = 'low',
    this.expiresAt,
    this.resolution,
  });

  final String id;
  final String botId;
  final String? runId;
  final String? sessionId;
  final String? promptId;

  /// `approval` | `clarify` | `failure`.
  final String kind;
  final String summary;
  final Map<String, Object?> payload;
  final String risk;
  final String status;
  final bool answerable;
  final DateTime? expiresAt;
  final Map<String, Object?>? resolution;
}

class RunDto {
  const RunDto({
    required this.runId,
    required this.status,
    this.title,
    this.startedAt,
    this.endedAt,
  });

  final String runId;
  final String status;
  final String? title;
  final DateTime? startedAt;
  final DateTime? endedAt;
}

/// One event of a run stream (`GET .../v1/runs/{id}/events`, §5).
sealed class RunStreamEvent {
  const RunStreamEvent(this.id);

  /// The per-run seq (the SSE `id:`).
  final int id;
}

/// A Hermes `RunEvent`, forwarded in Hermes's own shape.
final class RunEventMessage extends RunStreamEvent {
  const RunEventMessage(super.id, {required this.event, this.data = const {}});

  /// The SSE `event:` name.
  final String event;
  final Map<String, Object?> data;
}

/// `event: snapshot`, sent when the resume ID is older than the ring.
final class RunSnapshot extends RunStreamEvent {
  const RunSnapshot(super.id, {required this.run, this.stepsTruncated = true});
  final RunDto run;
  final bool stepsTruncated;
}

/// One event of `GET /events` (§6).
sealed class CompanionStreamEvent {
  const CompanionStreamEvent();
}

final class CompanionEventMessage extends CompanionStreamEvent {
  const CompanionEventMessage({
    required this.seq,
    required this.kind,
    this.payload = const {},
  });

  final int seq;

  /// `run.started`, `approval.requested`, `inbox.changed`, ...
  final String kind;
  final Map<String, Object?> payload;
}

/// `event: reset`: the stored seq was pruned on the server.
final class CompanionReset extends CompanionStreamEvent {
  const CompanionReset();
}

/// A bot (Hermes profile) from `GET /bots`.
class BotDto {
  const BotDto({required this.id, required this.name, this.color});
  final String id;
  final String name;
  final String? color;
}

/// A Hermes session (PROVISIONAL shape: Hermes passes it through).
class SessionDto {
  const SessionDto({
    required this.id,
    this.title,
    this.pinned = false,
    this.archived = false,
    this.lastActive,
  });
  final String id;
  final String? title;

  /// Hermes's sidebar flags (`PATCH .../api/sessions/{id}`).
  final bool pinned;
  final bool archived;

  /// When the session was last used, if Hermes says.
  final DateTime? lastActive;
}

/// One event of a chat-stream turn's reply (PROVISIONAL, the same names as
/// the run stream: `message.delta`, `tool.started`, `tool.completed`,
/// `run.completed`, `run.failed`).
sealed class ChatStreamEvent {
  const ChatStreamEvent();
}

final class ChatTextDelta extends ChatStreamEvent {
  const ChatTextDelta(this.text);
  final String text;
}

/// A tool chip: [started] false means it finished.
final class ChatToolEvent extends ChatStreamEvent {
  const ChatToolEvent({
    required this.started,
    required this.label,
    this.ok = true,
    this.preview,
    this.args,
  });
  final bool started;

  /// The tool's name as Hermes gives it (`terminal`, `web_search`, …).
  final String label;

  /// False for `tool.failed`.
  final bool ok;

  /// What the tool was asked (a command, a query), when Hermes says; on a
  /// finished tool, the start of its output when Hermes sends it (runs).
  final String? preview;

  /// The tool's arguments (JSON text), when Hermes sends them.
  final String? args;
}

/// A glimpse of the model's thinking during a turn: Hermes sends the first
/// part of each step's reasoning as it becomes available.
final class ChatThinking extends ChatStreamEvent {
  const ChatThinking(this.text);
  final String text;
}

/// One tool's call and answer in a turn's transcript.
typedef ToolResult = ({String name, String? args, String? output});

/// The turn ended: [failed] when Hermes reported an error, [stopped] when
/// it was stopped on request (`run.cancelled`). [reasoning] is the full
/// thinking of each step and [tools] each tool's arguments and output, in
/// order, when Hermes includes the turn's transcript
/// (`run.completed.messages`).
final class ChatDone extends ChatStreamEvent {
  const ChatDone({
    this.failed = false,
    this.stopped = false,
    this.reasoning = const [],
    this.tools = const [],
  });
  final bool failed;
  final bool stopped;
  final List<String> reasoning;
  final List<ToolResult> tools;
}

/// An accepted chat-stream turn: the companion's ID for it (the
/// `X-Companion-Run-Id` header) and the reply as it streams.
class ChatTurn {
  const ChatTurn({this.runKey, required this.events});

  /// `runs.run_id` on the companion, which inbox items and failures of this
  /// turn carry. Null when the server sent no header.
  final String? runKey;
  final Stream<ChatStreamEvent> events;
}

abstract interface class CompanionGateway {
  /// `GET /bots`.
  Future<List<BotDto>> listBots();

  /// `GET .../api/sessions`.
  Future<List<SessionDto>> listSessions(String botId);

  /// `POST .../api/sessions`.
  Future<SessionDto> createSession(String botId);

  /// `GET /capabilities`.
  Future<CapabilitiesDto> getCapabilities();

  /// `GET /inbox?status=pending` (also returns unanswerable items).
  Future<List<InboxItemDto>> getPendingInbox();

  /// `GET /messages?after=`: messages bots sent on their own, oldest first,
  /// at most a page of 100.
  Future<List<BotMessageDto>> listMessages({int after = 0});

  /// `POST /bots/{id}/bot-chat`: the id of the bot's Bot Chat session,
  /// made if it has none yet.
  Future<String> openBotChat(String botId);

  /// `GET /bots/{botId}/hermes/api/sessions/{id}/messages`: the latest
  /// [limit] rows of a session's transcript in Hermes, oldest
  /// first: how a reply whose stream was lost is finished.
  Future<List<TranscriptRow>> listSessionTranscript(
    String botId,
    String sessionId, {
    int limit = 100,
  });

  Future<RunDto> getRun(String botId, String runId);

  /// `GET /bots/{botId}/hermes/v1/runs/{runId}/events` with `Last-Event-ID`.
  Stream<RunStreamEvent> runEvents(
    String botId,
    String runId, {
    int? lastEventId,
  });

  /// `GET /events` with `Last-Event-ID`.
  Stream<CompanionStreamEvent> events({int? lastSeq});

  /// Sends a main-thread message as a chat-stream turn
  /// (`POST .../api/sessions/{sessionId}/chat/stream`). Completes when the
  /// companion accepted the turn, with the reply's events. [images] are
  /// `data:` URLs: with any, the message goes as text and image parts.
  Future<ChatTurn> sendChatMessage({
    required String botId,
    required String sessionId,
    required String content,
    required String idempotencyKey,
    List<String> images = const [],
  });

  /// `POST .../v1/runs` with `Idempotency-Key` and `X-Hermes-Session-Id`.
  /// With [images], `input` is one user message of text and image parts.
  Future<RunDto> createRun({
    required String botId,
    required String? sessionId,
    required String input,
    required String idempotencyKey,
    List<String> images = const [],
  });

  /// `POST /bots/{botId}/files`: puts a file on the machine for the bot to
  /// open. Returns its path there. [RejectedError] `file_too_large` (413).
  Future<String> uploadFile(
    String botId, {
    required String name,
    required List<int> bytes,
  });

  /// `POST /inbox/{itemId}/resolve`.
  Future<InboxItemDto> resolve(String itemId, Map<String, Object?> body);

  /// `POST /inbox/{itemId}/retry`: re-asks an expired item (§6). Returns the
  /// new run's id, or null when the re-ask went as a chat-stream turn.
  Future<String?> retryInboxItem(String itemId);

  /// `POST .../v1/runs/{runId}/stop` (idempotent). [runId] may be a chat
  /// turn's `X-Companion-Run-Id`: the companion stops its Hermes run.
  Future<void> stopRun(String botId, String runId);

  /// `POST .../v1/runs/{runId}/steer`: adds [text] to the running turn.
  /// [RejectedError] (409) when Hermes cannot take it now.
  Future<void> steerRun(String botId, String runId, String text);

  /// `PATCH .../api/sessions/{sessionId}`: only the fields given change.
  Future<SessionDto> updateSession(
    String botId,
    String sessionId, {
    String? title,
    bool? pinned,
    bool? archived,
  });

  /// `DELETE .../api/sessions/{sessionId}`. [RejectedError] with status 409
  /// while a turn is running in it.
  Future<void> deleteSession(String botId, String sessionId);

  /// `GET /bots/{botId}/sessions/archived`: the bot's archived chats.
  Future<List<SessionDto>> listArchivedSessions(String botId);
}
