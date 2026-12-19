import '../../../core/network/backoff.dart' show randomUuid;
import '../../chat/hermes_chat.dart';
import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';

// One chat's model and reasoning effort, kept on the Hermes session itself
// (`session.mutate`, operations `model` and `reasoning`, as Hermes's own
// apps set them). A chat whose model is the bot's counts as using the
// bot's.

/// Reasoning efforts Hermes takes.
const reasoningEfforts = [
  'none',
  'minimal',
  'low',
  'medium',
  'high',
  'xhigh',
  'max',
  'ultra',
];

/// What a model that declares no levels of its own is offered.
const defaultEfforts = ['low', 'medium', 'high', 'xhigh'];

/// Whether [model] takes a reasoning effort, and which, from Hermes's
/// `/api/model/options`.
({bool reasoning, List<String> efforts}) effortsFor(
  Object? options,
  String provider,
  String model,
) {
  final rows = jsonMaps(jsonMap(options)['providers']);
  Map<String, Object?>? row;
  for (final r in rows) {
    if (r['slug'] == provider && jsonMap(r['capabilities'])[model] != null) {
      row = r;
      break;
    }
  }
  row ??= rows
      .where((r) => jsonMap(r['capabilities'])[model] != null)
      .firstOrNull;
  final caps = row == null
      ? const <String, Object?>{}
      : jsonMap(jsonMap(row['capabilities'])[model]);
  if (caps['reasoning'] == false) return (reasoning: false, efforts: const []);
  final declared = [
    for (final e in (caps['reasoning_efforts'] as List?) ?? const [])
      if (e is String && e != 'none' && reasoningEfforts.contains(e)) e,
  ];
  return (
    reasoning: true,
    efforts: [
      if (caps['can_disable_reasoning'] != false) 'none',
      ...declared.isEmpty ? defaultEfforts : declared,
    ],
  );
}

/// The bot's own model (`/api/profiles`); the default bot's when it has
/// none.
Future<({String provider, String model})> botModel(
  HermesContext ctx,
  String bot,
) async {
  final r = jsonMap(await ctx.rest.get('/api/profiles'));
  final models = {
    for (final p in jsonMaps(r['profiles']))
      if (p['name'] is String)
        (p['is_default'] == true ? defaultBotId : p['name']! as String): (
          provider: nonEmpty(p['provider']) ?? '',
          model: nonEmpty(p['model']) ?? '',
        ),
  };
  final own = models[bot];
  if (own != null && own.model.isNotEmpty) return own;
  return models[defaultBotId] ?? (provider: '', model: '');
}

Future<Map<String, Object?>> _settings(
  HermesContext ctx,
  String bot,
  String sid,
) async {
  final chat = HermesChat.of(ctx);
  await chat.attach(bot, sid, force: true);
  final info = chat.infoOf(sid);
  final bm = await botModel(ctx, bot);
  final model = nonEmpty(info['model']);
  final provider = nonEmpty(info['provider']);
  final own = model != null && model != bm.model;
  final effort = nonEmpty(info['reasoning_effort'])?.toLowerCase();
  var caps = (reasoning: true, efforts: ['none', ...defaultEfforts]);
  try {
    caps = effortsFor(
      await ctx.rest.get('/api/model/options', bot: bot),
      own ? provider ?? '' : bm.provider,
      own ? model : bm.model,
    );
  } on HermesHttpError {
    // Without the catalog the usual levels are offered.
  }
  return {
    'model': own ? model : null,
    'provider': own ? provider : null,
    'reasoningEffort': effort != null && reasoningEfforts.contains(effort)
        ? effort
        : null,
    'bot': {'provider': bm.provider, 'model': bm.model},
    'reasoning': caps.reasoning,
    'efforts': caps.efforts,
  };
}

/// `GET /bots/{id}/sessions/{sid}/settings`.
Future<HermesResponse> getChatSettings(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  return HermesResponse.json(await _settings(ctx, bot, req.param('sid')));
}

/// `PUT /bots/{id}/sessions/{sid}/settings`: `model` ('' = the bot's),
/// `provider`, `reasoningEffort` ('' = the bot's).
Future<HermesResponse> putChatSettings(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final sid = req.param('sid');
  final body = req.jsonBody;
  final model = body['model'];
  final effort = body['reasoningEffort'];
  if (effort is String &&
      effort.isNotEmpty &&
      !reasoningEfforts.contains(effort.trim().toLowerCase())) {
    throw HermesProblem(
      400,
      'validation_failed',
      'reasoningEffort must be one of ${reasoningEfforts.join(', ')}',
    );
  }
  if (model is String) {
    final m = model.trim();
    final provider = body['provider'] is String
        ? (body['provider']! as String).trim()
        : '';
    await _mutate(ctx, bot, sid, 'model', {
      'model': m.isEmpty ? 'reset' : m,
      if (m.isNotEmpty && provider.isNotEmpty) 'provider': provider,
    });
  }
  if (effort is String) {
    final e = effort.trim().toLowerCase();
    await _mutate(ctx, bot, sid, 'reasoning', {'effort': e.isEmpty ? null : e});
  }
  return HermesResponse.json(await _settings(ctx, bot, sid));
}

/// `session.mutate` fenced by the session's revision and generation; once
/// more when another change crossed it.
Future<void> _mutate(
  HermesContext ctx,
  String bot,
  String sid,
  String operation,
  Map<String, Object?> payload,
) async {
  final chat = HermesChat.of(ctx);
  for (var attempt = 0; ; attempt++) {
    await chat.attach(bot, sid, force: attempt > 0);
    final fence = chat.fencesOf(sid)!;
    try {
      final r = await ctx.socket.callMap('session.mutate', {
        'profile': bot,
        'session_id': sid,
        'request_id': randomUuid(),
        'expected_revision': fence.revision,
        'expected_generation': fence.generation,
        'operation': operation,
        'payload': payload,
      });
      final status = r['status'];
      if (status == 'confirmation_required') {
        throw const HermesProblem(
          409,
          'confirmation_required',
          'Hermes asks to confirm this model on the machine',
        );
      }
      if (operation == 'model' && r['ok'] == false) {
        throw const HermesProblem(400, 'model_not_available');
      }
      return;
    } on HermesRpcError catch (e) {
      final reason = hermesRefusal(e);
      if ((reason == 'revision_conflict' || reason == 'stale_generation') &&
          attempt == 0) {
        continue;
      }
      if (reason == 'model_resolution_failed') {
        throw const HermesProblem(400, 'model_not_available');
      }
      rethrow;
    }
  }
}
