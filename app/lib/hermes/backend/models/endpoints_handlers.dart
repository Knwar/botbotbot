import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../bots/bot_meta.dart';
import '../bots/hermes_json.dart';
import '../hermes_backend.dart';
import 'models_handlers.dart' show setDefault;

/// Local model servers: OpenAI-compatible endpoints (oMLX, Ollama, LM
/// Studio, llama.cpp, vLLM, ...) kept as `providers.<id>` entries in each
/// bot's config.yaml. A profile reads only its own config and `.env`, so an
/// endpoint is written to every bot, and a new bot gets them too. Hermes
/// keeps the key in the bot's `.env`; the app learns only whether one is
/// set.
const endpointsHandlers = <String, HermesHandler>{
  'GET /models/endpoints': listModelEndpoints,
  'POST /models/endpoints': saveModelEndpoint,
  'POST /models/endpoints/test': testModelEndpoint,
  'DELETE /models/endpoints/{endpointId}': deleteModelEndpoint,
};

const _path = '/api/providers/custom-endpoints';
const _apiModes = {
  '',
  'chat_completions',
  'codex_responses',
  'anthropic_messages',
};

/// What the app sends for "keep the saved secret".
const secretPlaceholder = '<kept on the machine>';

/// Ids a local server must not take: a provider Hermes already has would
/// hide it in the pickers.
const _reserved = {
  'custom', 'local', 'auto', 'openrouter', 'anthropic', 'openai', 'gemini', //
  'nous', 'openai-codex', 'ollama', 'lmstudio', 'vllm', 'llamacpp',
};

/// Hermes probes `/models` with an 8 s timeout per URL: a slower answer
/// was a timeout, not a refusal.
const _probeTimeout = Duration(milliseconds: 7500);

typedef _Endpoint = ({
  String id,
  String name,
  String baseUrl,
  String model,
  List<String> models,
  String apiMode,
  bool hasApiKey,
  String? keyEnv,
  bool isCurrent,
  String source,
});

_Endpoint? _rowOf(Map<String, Object?> o) {
  final id = jStr(o['id']);
  final baseUrl = jStr(o['base_url']);
  if (id == null || baseUrl == null) return null;
  final ref = RegExp(r'^\$\{([A-Za-z_][A-Za-z0-9_]*)\}$')
      .firstMatch(jStr(o['api_key_preview']) ?? '');
  final mode = jStr(o['api_mode']) ?? '';
  return (
    id: id,
    name: jStr(o['name']) ?? id,
    baseUrl: baseUrl,
    model: jStr(o['model']) ?? '',
    models: jStrings(o['models']),
    apiMode: _apiModes.contains(mode) ? mode : '',
    hasApiKey: jBool(o['has_api_key']),
    keyEnv: ref?[1],
    isCurrent: jBool(o['is_current']),
    source: jStr(o['source']) ?? 'providers',
  );
}

Future<List<_Endpoint>> _endpointsOf(HermesContext ctx, String bot) async => [
  for (final o in jMaps(jMap(await ctx.rest.get(_path, bot: bot))['endpoints']))
    ?_rowOf(o),
];

/// Each bot's endpoints, by bot id (the default bot first).
Future<Map<String, List<_Endpoint>>> _perBot(HermesContext ctx) async {
  final bots = await botIds(ctx);
  final lists = await Future.wait(bots.map((b) => _endpointsOf(ctx, b)));
  return {for (var i = 0; i < bots.length; i++) bots[i]: lists[i]};
}

/// A host that means "Hermes's own container", not the user's computer.
bool isLoopbackUrl(String url) {
  final u = Uri.tryParse(url);
  if (u == null) return false;
  final host = u.host.toLowerCase().replaceAll(RegExp(r'^\[|\]$'), '');
  return host == 'localhost' ||
      host.endsWith('.localhost') ||
      host == '0.0.0.0' ||
      host == '::1' ||
      host == '::' ||
      host.startsWith('127.');
}

Map<String, Object?> _json(
  _Endpoint e,
  List<String> bots,
  String defaultProvider,
) => {
  'id': e.id,
  'name': e.name,
  'baseUrl': e.baseUrl,
  'model': e.model,
  'models': e.models,
  'apiMode': e.apiMode,
  'hasApiKey': e.hasApiKey,
  'isDefault':
      e.isCurrent ||
      defaultProvider.toLowerCase().replaceFirst(RegExp('^custom:'), '') ==
          e.id.toLowerCase(),
  // A bare `provider: custom` from deploy/.env (MODEL_BASE_URL) is not a
  // providers entry Hermes can edit.
  'editable': e.source != 'direct-config',
  'bots': bots,
};

Future<List<Map<String, Object?>>> _list(
  HermesContext ctx, [
  Map<String, List<_Endpoint>>? all,
]) async {
  final results = await Future.wait<Object?>([
    if (all == null) _perBot(ctx) else Future.value(all),
    profileModels(ctx),
  ]);
  final perBot = results[0]! as Map<String, List<_Endpoint>>;
  final provider =
      (results[1]! as Map<String, ProfileModel>)[defaultBotId]?.provider ?? '';
  final first = <String, _Endpoint>{};
  final bots = <String, List<String>>{};
  for (final MapEntry(key: bot, value: list) in perBot.entries) {
    for (final e in list) {
      first.putIfAbsent(e.id, () => e);
      (bots[e.id] ??= []).add(bot);
    }
  }
  return [for (final e in first.values) _json(e, bots[e.id]!, provider)];
}

/// `GET /models/endpoints`: the default bot's first, then any only other
/// bots have.
Future<HermesResponse> listModelEndpoints(
  HermesContext ctx,
  HermesRequest req,
) async => HermesResponse.json(await _list(ctx));

/// One value of a bot's `.env` (an endpoint's key, to give it to another
/// bot): Hermes's `/api/env/reveal`, which allows a few a minute; null when
/// there is none or Hermes says no. Never logged or shown.
Future<String?> _envValue(HermesContext ctx, String bot, String name) async {
  try {
    final r = jMap(
      await ctx.rest.post('/api/env/reveal', bot: bot, body: {'key': name}),
    );
    return jText(r['value']);
  } on HermesException {
    return null;
  }
}

/// The saved key of endpoint [id], from a bot that has it.
Future<String?> _savedKey(
  HermesContext ctx,
  Map<String, List<_Endpoint>> all,
  String id,
) async {
  for (final MapEntry(key: bot, value: list) in all.entries) {
    final keyEnv = list.where((e) => e.id == id).firstOrNull?.keyEnv;
    if (keyEnv == null) continue;
    final v = await _envValue(ctx, bot, keyEnv);
    if (v != null) return v;
  }
  return null;
}

String _slug(String name) => name
    .trim()
    .replaceAll(RegExp('[^A-Za-z0-9_-]+'), '-')
    .replaceAll(RegExp(r'^[-_]+|[-_]+$'), '')
    .toLowerCase();

/// A new endpoint's id: from its name, never a built-in provider's or
/// another endpoint's.
Future<String> _newId(
  HermesContext ctx,
  String name,
  Map<String, List<_Endpoint>> all,
) async {
  final options = jMap(
    await ctx.rest.get('/api/model/options', bot: defaultBotId),
  );
  final taken = {
    for (final list in all.values)
      for (final e in list) e.id.toLowerCase(),
    for (final p in jMaps(options['providers']))
      if (jStr(p['slug']) != null && !jBool(p['is_user_defined']))
        jStr(p['slug'])!.toLowerCase(),
  };
  var base = _slug(name);
  if (base.isEmpty) base = 'local';
  if (_reserved.contains(base) || taken.contains(base)) base = '$base-local';
  var id = base;
  for (var n = 2; taken.contains(id); n++) {
    id = '$base-$n';
  }
  return id.length > 64 ? id.substring(0, 64) : id;
}

HermesProblem _invalid(String detail) =>
    HermesProblem(400, 'validation_failed', detail);

String _checkUrl(Object? raw) {
  final url = (jStr(raw) ?? '').trim().replaceFirst(RegExp(r'/+$'), '');
  final u = Uri.tryParse(url);
  if (u == null ||
      !(u.scheme == 'http' || u.scheme == 'https') ||
      u.host == '') {
    throw _invalid(
      'baseUrl must be a full http(s) URL, like http://192.168.1.20:8000/v1',
    );
  }
  return url;
}

String? _apiModeOf(Object? v) {
  if (v == null) return null;
  if (v is! String || !_apiModes.contains(v)) throw _invalid('unknown apiMode');
  return v;
}

/// The key a call sends: null = keep (absent, null or the placeholder).
String? _keyOf(Object? v) {
  if (v == null || v == secretPlaceholder) return null;
  if (v is! String) throw _invalid('apiKey must be a string');
  final key = v.trim();
  if (key.length > 4096 || key.contains(RegExp('[\r\n]'))) {
    throw _invalid('the key must be one line, up to 4096 characters');
  }
  return key;
}

const _notEditable = HermesProblem(
  409,
  'endpoint_not_editable',
  'this endpoint comes from MODEL_BASE_URL in deploy/.env; change it there',
);

/// `POST /models/endpoints`: adds or changes an endpoint on every bot (the
/// default bot first: when it refuses, nothing else changed).
Future<HermesResponse> saveModelEndpoint(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final name = (jStr(b['name']) ?? '').trim();
  final model = (jStr(b['model']) ?? '').trim();
  if (name.isEmpty || model.isEmpty) {
    throw _invalid('name and model are required');
  }
  final baseUrl = _checkUrl(b['baseUrl']);
  final apiMode = _apiModeOf(b['apiMode']);
  final key = _keyOf(b['apiKey']);
  final wantedId = jStr(b['id']);

  final all = await _perBot(ctx);
  final existing = wantedId == null
      ? null
      : all.values.expand((l) => l).where((e) => e.id == wantedId).firstOrNull;
  if (wantedId != null && existing == null) {
    throw const HermesProblem(
      404,
      'endpoint_not_found',
      'no local model server with this id',
    );
  }
  if (existing?.source == 'direct-config') throw _notEditable;
  final id = existing?.id ?? await _newId(ctx, name, all);
  final models = {
    model,
    for (final m in jStrings(b['models'])) m.trim(),
  }.where((m) => m.isNotEmpty).toList();
  bool has(String bot) => all[bot]!.any((e) => e.id == id);
  final copied = key == null && all.keys.any((bot) => !has(bot))
      ? await _savedKey(ctx, all, id)
      : null;
  for (final bot in all.keys) {
    await ctx.rest.post(
      _path,
      bot: bot,
      timeout: const Duration(seconds: 30),
      body: {
        'id': id,
        'name': name,
        'base_url': baseUrl,
        'model': model,
        'models': models,
        'discover_models': true,
        'make_default': false,
        'api_mode': ?apiMode,
        if (key != null)
          'api_key': key
        else if (!has(bot) && copied != null)
          'api_key': copied,
      },
    );
  }
  if (b['makeDefault'] == true) await setDefault(ctx, id, model);
  final saved = (await _list(ctx)).where((e) => e['id'] == id).firstOrNull;
  if (saved == null) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not keep the endpoint',
    );
  }
  return HermesResponse.json(saved);
}

/// `DELETE /models/endpoints/{endpointId}`: from every bot; refused while a
/// bot or scheduled tasks use it.
Future<HermesResponse> deleteModelEndpoint(
  HermesContext ctx,
  HermesRequest req,
) async {
  final id = req.param('endpointId');
  final all = await _perBot(ctx);
  final found = all.values
      .expand((l) => l)
      .where((e) => e.id == id)
      .firstOrNull;
  if (found == null) {
    throw const HermesProblem(
      404,
      'endpoint_not_found',
      'no local model server with this id',
    );
  }
  if (found.source == 'direct-config') throw _notEditable;
  final names = {
    id.toLowerCase(),
    found.name.toLowerCase(),
    found.name.toLowerCase().replaceAll(' ', '-'),
  };
  bool uses(String provider) => names.contains(
    provider.trim().toLowerCase().replaceFirst(RegExp('^custom:'), ''),
  );
  final results = await Future.wait<Object?>([
    profileModels(ctx),
    ctx.rest.get('/api/config', bot: defaultBotId),
  ]);
  final using = [
    for (final MapEntry(key: bot, value: m)
        in (results[0]! as Map<String, ProfileModel>).entries)
      if (uses(m.provider)) bot,
  ];
  final cron = jMap(jMap(results[1])['cron']);
  if (using.isNotEmpty ||
      ((jStr(cron['model']) ?? '').isNotEmpty &&
          uses(jStr(cron['model_provider']) ?? ''))) {
    final who = using.isNotEmpty
        ? 'bots on its models: ${using.join(', ')}'
        : 'scheduled tasks are pinned to its model';
    throw HermesProblem(
      409,
      'endpoint_in_use',
      'Move them to another model first ($who)',
    );
  }
  for (final MapEntry(key: bot, value: list) in all.entries) {
    if (!list.any((e) => e.id == id)) continue;
    try {
      await ctx.rest.delete('$_path/${Uri.encodeComponent(id)}', bot: bot);
    } on HermesHttpError catch (e) {
      if (e.status != 404) rethrow;
    }
  }
  return const HermesResponse.noContent();
}

String? _problemOf(Map<String, Object?> r, String url, Duration elapsed) {
  if (r['ok'] == true) return null;
  final message = jStr(r['message']) ?? '';
  if (r['reachable'] == false) {
    if (isLoopbackUrl(url)) return 'loopback';
    return elapsed >= _probeTimeout ? 'timeout' : 'unreachable';
  }
  if (RegExp('rejected the API key', caseSensitive: false).hasMatch(message)) {
    return 'auth';
  }
  if (RegExp(r'HTTP 404\b').hasMatch(message) &&
      !RegExp('POST /').hasMatch(message)) {
    return 'not_found';
  }
  if (RegExp('does not serve the', caseSensitive: false).hasMatch(message)) {
    return 'wrong_api';
  }
  if (RegExp('advertised no models', caseSensitive: false).hasMatch(message)) {
    return 'no_models';
  }
  if (RegExp('model list', caseSensitive: false).hasMatch(message)) {
    return 'not_openai';
  }
  return 'http_error';
}

/// `POST /models/endpoints/test`: Hermes reaches the server from where the
/// bots run, and lists its models.
Future<HermesResponse> testModelEndpoint(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final baseUrl = _checkUrl(b['baseUrl']);
  final apiMode = _apiModeOf(b['apiMode']);
  var key = _keyOf(b['apiKey']);
  final id = jStr(b['id']);
  if (key == null && id != null) {
    key = await _savedKey(ctx, await _perBot(ctx), id);
  }
  final started = ctx.now();
  // Hermes tries `<url>/models` and `<url>/v1/models` (8 s each), then the
  // chat route.
  final r = jMap(
    await ctx.rest.post(
      '$_path/validate',
      bot: defaultBotId,
      timeout: const Duration(seconds: 45),
      body: {
        'name': 'test',
        'base_url': baseUrl,
        'model': (jStr(b['model']) ?? '').trim(),
        if (key != null && key.isNotEmpty) 'api_key': key,
        'api_mode': ?apiMode,
      },
    ),
  );
  final problem = _problemOf(r, baseUrl, ctx.now().difference(started));
  final message = jText(r['message']);
  final shown = message == null ? null : redactSecrets(message);
  return HermesResponse.json({
    'ok': problem == null,
    'reachable': r['reachable'] != false,
    'problem': problem,
    'message': shown == null || shown.length <= 500
        ? shown
        : shown.substring(0, 500),
    'models': jStrings(r['models']),
    'baseUrl': jStr(r['resolved_base_url']) ?? baseUrl,
  });
}

/// Gives new bot [bot] the machine's endpoints, from the bot it was made
/// from (or the default bot). Keys come along only when Hermes reveals
/// them.
Future<void> copyEndpointsTo(
  HermesContext ctx,
  String bot, {
  String from = defaultBotId,
}) async {
  final lists = await Future.wait([
    _endpointsOf(ctx, from),
    _endpointsOf(ctx, bot),
  ]);
  final have = {for (final e in lists[1]) e.id};
  for (final e in lists[0]) {
    if (have.contains(e.id) || e.source == 'direct-config') continue;
    final key = e.keyEnv == null ? null : await _envValue(ctx, from, e.keyEnv!);
    await ctx.rest.post(
      _path,
      bot: bot,
      timeout: const Duration(seconds: 30),
      body: {
        'id': e.id,
        'name': e.name,
        'base_url': e.baseUrl,
        'model': e.model,
        'models': e.models,
        'api_mode': e.apiMode,
        'discover_models': true,
        'make_default': false,
        'api_key': ?key,
      },
    );
  }
}
