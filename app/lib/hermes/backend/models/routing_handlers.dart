import '../../rest/hermes_rest.dart';
import '../bots/bot_meta.dart';
import '../bots/hermes_json.dart';
import '../hermes_backend.dart';
import 'raw_config.dart';

/// The models a bot falls back to, in order, when its own fails
/// (`fallback_providers` in config.yaml), and how OpenRouter picks the
/// provider behind a model (`provider_routing`).
///
/// Hermes's `PUT /api/config` merges and cannot take a setting out, so
/// these are edited in the raw file (`/api/config/raw`), setting by
/// setting. Hermes re-reads the fallback list for each new turn; provider
/// routing is read when the gateway starts, so it takes a restart.
const routingHandlers = <String, HermesHandler>{
  'GET /models/routing': getModelRouting,
  'PUT /models/routing': setModelRouting,
  'PUT /models/fallbacks': setModelFallbacks,
};

const _sorts = {'price', 'throughput', 'latency'};
final _slug = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._/:@-]{0,127}$');

/// Fields of a fallback entry kept as they are (an endpoint and its key),
/// never sent to the phone.
const _kept = [
  'base_url',
  'key_env',
  'api_key_env',
  'api_key',
  'api_mode',
  'reasoning_echo',
  'reasoning_effort',
];

HermesProblem _invalid(String detail) =>
    HermesProblem(400, 'validation_failed', detail);

List<Map<String, Object?>> _fallbacksOf(Map<String, Object?> cfg) {
  final raw = cfg['fallback_providers'];
  final list = raw is List ? jMaps(raw) : [if (raw is Map) jMap(raw)];
  return [
    for (final f in list)
      if (jStr(f['provider']) != null && jStr(f['model']) != null) f,
  ];
}

/// The bots a change is for: all when [v] is absent or empty.
Future<List<String>> botsFor(HermesContext ctx, Object? v) async {
  final all = await botIds(ctx);
  final wanted = jStrings(v);
  if (wanted.isEmpty) return all;
  for (final b in wanted) {
    if (!all.contains(b)) throw const HermesProblem(404, 'bot_not_found');
  }
  return wanted;
}

/// `GET /models/routing?bot=`: the default bot when none is named.
Future<HermesResponse> getModelRouting(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.queryParam('bot') ?? defaultBotId;
  await requireBot(ctx, bot);
  final cfg = jMap(await ctx.rest.get('/api/config', bot: bot));
  final pr = jMap(cfg['provider_routing']);
  final sort = jStr(pr['sort']);
  return HermesResponse.json({
    'bot': bot,
    'fallbacks': [
      for (final f in _fallbacksOf(cfg))
        {
          'provider': jStr(f['provider']),
          'model': jStr(f['model']),
          'custom': (jStr(f['base_url']) ?? '').isNotEmpty,
        },
    ],
    'routing': {
      'sort': sort != null && _sorts.contains(sort) ? sort : '',
      'only': jStrings(pr['only']),
      'ignore': jStrings(pr['ignore']),
      'order': jStrings(pr['order']),
      'requireParameters': pr['require_parameters'] == true,
      'denyDataCollection': pr['data_collection'] == 'deny',
    },
  });
}

/// `PUT /models/fallbacks`: the list, in order, for some bots or all. An
/// entry kept from before keeps its endpoint settings.
Future<HermesResponse> setModelFallbacks(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final wanted = <({String provider, String model})>[];
  final seen = <String>{};
  for (final f in jMaps(b['fallbacks'])) {
    final provider = (jStr(f['provider']) ?? '').trim();
    final model = (jStr(f['model']) ?? '').trim();
    if (!_slug.hasMatch(provider) || model.isEmpty || model.length > 200) {
      throw _invalid('each fallback needs a provider and a model');
    }
    if (!seen.add('$provider\u0000$model')) {
      throw _invalid('$model is listed twice');
    }
    wanted.add((provider: provider, model: model));
  }
  if (jList(b['fallbacks']).length != wanted.length) {
    throw _invalid('each fallback needs a provider and a model');
  }
  for (final bot in await botsFor(ctx, b['bots'])) {
    final text = await readRawConfig(ctx, bot);
    final before = _fallbacksOf(parseConfig(text));
    final next = [
      for (final f in wanted)
        () {
          final old = before
              .where(
                (o) =>
                    jStr(o['provider']) == f.provider &&
                    jStr(o['model']) == f.model,
              )
              .firstOrNull;
          return <String, Object?>{
            'provider': f.provider,
            'model': f.model,
            if (old != null)
              for (final k in _kept)
                if (old.containsKey(k)) k: old[k],
          };
        }(),
    ];
    final e = configEditor(text);
    removeAt(e, ['fallback_model']);
    if (next.isEmpty) {
      removeAt(e, ['fallback_providers']);
    } else {
      setAt(e, ['fallback_providers'], next);
    }
    await writeRawConfig(ctx, bot, e.toString());
  }
  return const HermesResponse.json({'restartRequired': false});
}

List<String>? _slugs(Object? v, String what) {
  if (v == null) return null;
  if (v is! List) throw _invalid('$what must be a list');
  final out = <String>{
    for (final x in v)
      if (x is String && x.trim().isNotEmpty) x.trim(),
  }.toList();
  for (final x in out) {
    if (!_slug.hasMatch(x)) {
      final shown = x.length > 40 ? x.substring(0, 40) : x;
      throw _invalid('not a provider name in $what: $shown');
    }
  }
  return out;
}

/// `PUT /models/routing`: OpenRouter's provider routing, for some bots or
/// all. A field left out stays; an empty list or no sort takes it out.
Future<HermesResponse> setModelRouting(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final changes = <String, Object?>{}; // null = take it out
  if (b.containsKey('sort')) {
    final sort = b['sort'];
    if (sort != null &&
        (sort is! String || (sort != '' && !_sorts.contains(sort)))) {
      throw _invalid('sort must be price, throughput or latency');
    }
    changes['sort'] = sort == '' ? null : sort;
  }
  for (final (field, key) in [
    ('only', 'only'),
    ('ignore', 'ignore'),
    ('order', 'order'),
  ]) {
    final list = _slugs(b[field], field);
    if (list != null) changes[key] = list.isEmpty ? null : list;
  }
  if (b['requireParameters'] is bool) {
    changes['require_parameters'] = b['requireParameters'] == true
        ? true
        : null;
  }
  if (b['denyDataCollection'] is bool) {
    changes['data_collection'] = b['denyDataCollection'] == true
        ? 'deny'
        : null;
  }
  for (final bot in await botsFor(ctx, b['bots'])) {
    if (changes.isEmpty) break;
    final text = await readRawConfig(ctx, bot);
    final e = configEditor(text);
    for (final MapEntry(:key, :value) in changes.entries) {
      if (value == null) {
        removeAt(e, ['provider_routing', key]);
      } else {
        setAt(e, ['provider_routing', key], value);
      }
    }
    removeIfEmpty(e, ['provider_routing']);
    await writeRawConfig(ctx, bot, e.toString());
  }
  return const HermesResponse.json({'restartRequired': true});
}
