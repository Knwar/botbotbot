import '../../../core/network/backoff.dart' show randomUuid;
import '../../chat/hermes_chat.dart';
import '../../chat/hermes_chat_gateway.dart' show runStatusOfReceipt;
import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';

// Hermes's run calls (`/v1/runs`) answered with the session protocol: a run
// is one message (an admission) in a session, its id `chat:<session>:
// <admission>`. Their event stream is not answered here: the app follows
// a run's events on the socket (`HermesChatGateway.runEvents`).

({String sessionId, String admissionId}) _run(HermesRequest req) {
  final key = parseTurnKey(req.param('rid'));
  if (key == null) throw const HermesProblem(404, 'run_not_found');
  return key;
}

/// `POST /bots/{id}/hermes/v1/runs` `{input}`, in the session of
/// `X-Hermes-Session-Id` (a new one without it).
Future<HermesResponse> createRun(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final input = req.jsonBody['input'];
  if (input is! String || input.trim().isEmpty) {
    throw const HermesProblem(
      400,
      'validation_failed',
      'input must be text here',
    );
  }
  final chat = HermesChat.of(ctx);
  final sid =
      nonEmpty(req.headers['x-hermes-session-id']) ??
      nonEmpty(req.jsonBody['session_id']) ??
      (await chat.create(bot))['session_id']! as String;
  final sent = await chat.send(
    bot: bot,
    sid: sid,
    text: input,
    submissionId: nonEmpty(req.headers['idempotency-key']) ?? randomUuid(),
  );
  sent.events.listen(null, onError: (Object _) {}).cancel().ignore();
  return HermesResponse.json({
    'id': turnKey(sid, sent.admissionId),
    'run_id': turnKey(sid, sent.admissionId),
    'session_id': sid,
    'status': 'running',
  });
}

/// `GET /bots/{id}/hermes/v1/runs/{rid}`.
Future<HermesResponse> getRun(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final key = _run(req);
  final Map<String, Object?> r;
  try {
    r = await HermesChat.of(ctx).receipt(bot, key.sessionId, key.admissionId);
  } on HermesRpcError catch (e) {
    if (hermesRefusal(e) == 'not_found') {
      throw const HermesProblem(404, 'run_not_found');
    }
    rethrow;
  }
  return HermesResponse.json({
    'id': req.param('rid'),
    'session_id': key.sessionId,
    'status': runStatusOfReceipt(r),
  });
}

/// `POST /bots/{id}/hermes/v1/runs/{rid}/stop` (idempotent).
Future<HermesResponse> stopRun(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final key = _run(req);
  try {
    await HermesChat.of(ctx).stop(bot, key.sessionId, key.admissionId);
  } on HermesRpcError catch (e) {
    final reason = hermesRefusal(e);
    if (reason != 'stale_generation' && reason != 'terminal') rethrow;
  }
  return const HermesResponse.json({'ok': true});
}

/// `POST /bots/{id}/hermes/v1/runs/{rid}/steer` `{input}`.
Future<HermesResponse> steerRun(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final key = _run(req);
  final text = req.jsonBody['input'] ?? req.jsonBody['text'];
  if (text is! String || text.trim().isEmpty) {
    throw const HermesProblem(400, 'validation_failed', 'input is required');
  }
  await HermesChat.of(ctx).steer(bot, key.sessionId, text);
  return const HermesResponse.json({'ok': true});
}
