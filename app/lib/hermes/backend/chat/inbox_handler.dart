import '../../chat/hermes_chat.dart';
import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';

// The inbox: the approvals and questions Hermes waits on, read from the
// bots' sessions (`session.active_list` says which wait; attaching one
// gives its open prompts) and answered with `approval.respond` /
// `clarify.respond`. Hermes keeps no history of answered ones, so only
// open items are listed.

/// Commands and words that make an approval high risk (the companion's
/// list, `inbox/risk.ts`; it can only grow).
final riskPatterns = [
  RegExp(r'\brm\s+-\w*[rf]', caseSensitive: false),
  RegExp(r'\bsudo\b', caseSensitive: false),
  RegExp(r'\bdd\b', caseSensitive: false),
  RegExp(r'\bmkfs', caseSensitive: false),
  RegExp(r'chmod\s+(-R\s+)?777', caseSensitive: false),
  RegExp(r'(curl|wget)[^|]*\|\s*(ba)?sh', caseSensitive: false),
  RegExp(r'git\s+push', caseSensitive: false),
  RegExp(r'\bDROP\s+(TABLE|DATABASE)\b', caseSensitive: false),
  RegExp(r'\bDELETE\s+FROM\b', caseSensitive: false),
  RegExp(
    r'\b(pay|payment|invoice|transfer|purchase|checkout)\b',
    caseSensitive: false,
  ),
];

const riskToolWords = ['send', 'email', 'post', 'publish'];

/// `high` when Hermes flags it, its tool sends or publishes, or its command
/// matches [riskPatterns].
String riskOf(Map<String, Object?> d) {
  if (d['risk'] == 'high' || d['dangerous'] == true) return 'high';
  final tool = '${d['tool_name'] ?? d['tool'] ?? ''}'.toLowerCase();
  if (riskToolWords.any(tool.contains)) return 'high';
  final text = [d['command'], d['description']].whereType<String>().join('\n');
  return riskPatterns.any((r) => r.hasMatch(text)) ? 'high' : 'low';
}

String _summaryOf(HermesPrompt p) {
  final d = p.data;
  final s = p.kind == 'clarify'
      ? nonEmpty(d['question']) ?? 'Question'
      : nonEmpty(d['command']) ??
            nonEmpty(d['description']) ??
            'Approval needed';
  return s.length <= 200 ? s : '${s.substring(0, 199)}…';
}

/// The contract's `InboxItem` for [p].
Map<String, Object?> inboxItemJson(
  HermesPrompt p, {
  String status = 'pending',
  Map<String, Object?>? resolution,
  DateTime? resolvedAt,
}) {
  final timeout = p.data['timeout_s'];
  return {
    'id': p.itemId,
    'botId': p.bot,
    'runId': p.admissionId == null
        ? null
        : turnKey(p.sessionId, p.admissionId!),
    'sessionId': p.sessionId,
    'kind': p.kind,
    'promptId': p.promptId,
    'summary': _summaryOf(p),
    'payload': p.data,
    'risk': p.kind == 'approval' ? riskOf(p.data) : 'low',
    'status': status,
    'answerable': status == 'pending',
    'createdAt': p.seenAt.toUtc().toIso8601String(),
    'expiresAt': p.live && timeout is num && timeout > 0
        ? p.seenAt
              .add(Duration(milliseconds: (timeout * 1000).round()))
              .toUtc()
              .toIso8601String()
        : null,
    'resolvedAt': resolvedAt?.toUtc().toIso8601String(),
    'resolvedByDevice': null,
    'resolution': resolution,
  };
}

/// `GET /inbox`: the open approvals and questions of every bot.
Future<HermesResponse> listInbox(HermesContext ctx, HermesRequest req) async {
  final status = req.queryParam('status') ?? 'pending';
  if (status != 'pending' && status != 'all') {
    return const HermesResponse.json(<Object?>[]);
  }
  final prompts = await HermesChat.of(ctx).prompts(await chatBotIds(ctx));
  prompts.sort((a, b) => a.seenAt.compareTo(b.seenAt));
  return HermesResponse.json([for (final p in prompts) inboxItemJson(p)]);
}

/// The open prompt of [itemId]; the bots' prompts are read again once when
/// it is not known yet. Throws 409 `already_resolved` for one answered or
/// withdrawn lately, 404 otherwise.
Future<HermesPrompt> _openPrompt(HermesContext ctx, String itemId) async {
  final chat = HermesChat.of(ctx);
  var p = chat.promptByItem(itemId);
  if (p == null && chat.settledByItem(itemId) == null) {
    await chat.prompts(await chatBotIds(ctx));
    p = chat.promptByItem(itemId);
  }
  if (p != null) return p;
  if (chat.settledByItem(itemId) != null) {
    throw const HermesProblem(
      409,
      'already_resolved',
      'this request was already answered',
    );
  }
  throw const HermesProblem(404, 'inbox_item_not_found');
}

const _choices = {'once', 'session', 'always', 'deny'};

/// `POST /inbox/{id}/resolve`: exactly one of `choice` (an approval),
/// `answer` or `choiceId` (a question) or `dismiss`.
Future<HermesResponse> resolveInboxItem(
  HermesContext ctx,
  HermesRequest req,
) async {
  final body = req.jsonBody;
  final keys = [
    'choice',
    'answer',
    'choiceId',
    'dismiss',
  ].where((k) => body[k] != null).toList();
  if (keys.length != 1) {
    throw const HermesProblem(
      400,
      'invalid_body',
      'send exactly one of choice, answer, choiceId or dismiss',
    );
  }
  if (keys.single == 'dismiss') {
    // Only failures and unanswerable items can be dismissed; Hermes's
    // prompts are always answerable.
    throw const HermesProblem(
      400,
      'invalid_body',
      'only a failure or an unanswerable item can be dismissed',
    );
  }
  final p = await _openPrompt(ctx, req.param('id'));
  final String? choice;
  final String? answer;
  final Map<String, Object?> resolution;
  if (p.kind == 'approval') {
    final c = body['choice'];
    if (c is! String || !_choices.contains(c)) {
      throw const HermesProblem(
        400,
        'invalid_body',
        'an approval takes choice: once, session, always or deny',
      );
    }
    choice = c;
    answer = null;
    resolution = {'choice': c};
  } else {
    final a = body['answer'] ?? body['choiceId'];
    if (a is! String) {
      throw const HermesProblem(
        400,
        'invalid_body',
        'a question takes answer or choiceId',
      );
    }
    choice = null;
    answer = a;
    resolution = body['answer'] != null ? {'answer': a} : {'choiceId': a};
  }
  final bool resolved;
  try {
    resolved = await HermesChat.of(ctx)
        .respond(p, choice: choice, answer: answer);
  } on HermesRpcError catch (e) {
    final reason = hermesRefusal(e);
    if (reason == 'not_found' || reason == 'already_resolved') {
      throw const HermesProblem(409, 'already_resolved');
    }
    rethrow;
  }
  if (!resolved) {
    throw const HermesProblem(
      409,
      'already_resolved',
      'someone else answered first',
    );
  }
  return HermesResponse.json(
    inboxItemJson(
      p,
      status: 'resolved',
      resolution: resolution,
      resolvedAt: ctx.now(),
    ),
  );
}

/// The message that asks the bot again for an approval that went away.
String retryMessage(String summary) =>
    "The approval for '$summary' expired before I answered. "
    'Please ask me again.';

/// `POST /inbox/{id}/retry`: asks the bot again, in the same session, for
/// an approval or question that went away unanswered. The re-ask goes as
/// a message (`runId` null).
Future<HermesResponse> retryInboxItem(
  HermesContext ctx,
  HermesRequest req,
) async {
  final chat = HermesChat.of(ctx);
  final id = req.param('id');
  final p = chat.settledByItem(id);
  if (p == null) {
    if (chat.promptByItem(id) != null) {
      throw const HermesProblem(
        409,
        'not_expired',
        'this request is still open',
      );
    }
    throw const HermesProblem(404, 'inbox_item_not_found');
  }
  final sent = await chat.send(
    bot: p.bot,
    sid: p.sessionId,
    text: retryMessage(_summaryOf(p)),
    submissionId: 'retry-${p.itemId}',
  );
  // The reply is read from the transcript.
  sent.events.listen(null, onError: (Object _) {}).cancel().ignore();
  return const HermesResponse.json({'runId': null});
}
