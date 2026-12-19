import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../bots/bot_meta.dart';
import '../bots/hermes_json.dart';
import '../hermes_backend.dart';
import 'endpoints_handlers.dart';
import 'routing_handlers.dart';

/// Models, providers and keys (A3, A4 of the design).
///
/// A profile reads keys only from its own `.env`, so a key is written to
/// every bot; the app learns only whether one is set (`/api/env`'s
/// `is_set`, never `redacted_value`). Sign-in to a provider is Hermes's
/// device-code flow: the phone opens the page, Hermes holds the poll.
const modelsHandlers = <String, HermesHandler>{
  'GET /models': getModels,
  'PUT /models/default': setDefaultModel,
  'PUT /models/scheduled': setScheduledModel,
  'POST /models/providers/{provider}/sign-in': startProviderSignIn,
  'GET /models/providers/{provider}/sign-in/{sessionId}': pollProviderSignIn,
  'GET /keys': listKeys,
  'PUT /keys/{name}': setKey,
  'DELETE /keys/{name}': deleteKey,
  ...endpointsHandlers,
  ...routingHandlers,
};

typedef _Known = ({String id, String name, String kind, String? keyName});

const List<_Known> _known = [
  (id: 'custom', name: 'Local endpoint', kind: 'endpoint', keyName: null),
  (
    id: 'openrouter',
    name: 'OpenRouter',
    kind: 'key',
    keyName: 'OPENROUTER_API_KEY',
  ),
  (
    id: 'anthropic',
    name: 'Anthropic',
    kind: 'key',
    keyName: 'ANTHROPIC_API_KEY',
  ),
  (id: 'openai', name: 'OpenAI', kind: 'key', keyName: 'OPENAI_API_KEY'),
  (
    id: 'gemini',
    name: 'Google AI Studio',
    kind: 'key',
    keyName: 'GEMINI_API_KEY',
  ),
  (id: 'nous', name: 'Nous Portal', kind: 'signin', keyName: null),
  (id: 'openai-codex', name: 'ChatGPT', kind: 'signin', keyName: null),
];

const _signIn = {'nous', 'openai-codex'};
final _keyName = RegExp(r'^[A-Z][A-Z0-9_]{1,63}$');

/// Keys the app never sets: each bot's own gateway identity and Hermes's
/// home.
final _notSettable = RegExp(r'^(API_SERVER_|HERMES_DASHBOARD|HERMES_HOME$)');

HermesProblem _invalid(String detail) =>
    HermesProblem(400, 'validation_failed', detail);

/// `/api/env` without its values: whether each key is set, and about it.
Map<
  String,
  ({
    bool isSet,
    String description,
    String? provider,
    bool isPassword,
    String? url,
    bool advanced,
  })
>
envStatus(Object? env) => {
  for (final e in jMap(env).entries)
    if (e.value is Map)
      e.key: (
        isSet: jMap(e.value)['is_set'] == true,
        description: jStr(jMap(e.value)['description']) ?? '',
        provider: jText(jMap(e.value)['provider']),
        isPassword: jMap(e.value)['is_password'] == true,
        url: jStr(jMap(e.value)['url']),
        advanced: jMap(e.value)['advanced'] == true,
      ),
};

/// `GET /models`.
Future<HermesResponse> getModels(HermesContext ctx, HermesRequest req) async =>
    HermesResponse.json(await readModels(ctx));

Future<Map<String, Object?>> readModels(HermesContext ctx) async {
  final r = await Future.wait<Object?>([
    ctx.rest.get('/api/model/options', bot: defaultBotId),
    ctx.rest.get('/api/env', bot: defaultBotId),
    ctx.rest.get('/api/providers/oauth', bot: defaultBotId),
    profileModels(ctx),
    ctx.rest.get('/api/config', bot: defaultBotId),
  ]);
  final opts = jMap(r[0]);
  final keys = envStatus(r[1]);
  final signIns = {
    for (final p in jMaps(jMap(r[2])['providers']))
      jStr(p['id']) ?? '': jMap(p['status']),
  };
  final options = {
    for (final p in jMaps(opts['providers'])) jStr(p['slug']) ?? '': p,
  };
  final models = r[3]! as Map<String, ProfileModel>;
  final def = models[defaultBotId];
  final defaultModel = jStr(opts['model']) ?? def?.model ?? '';
  final defaultProvider = jStr(opts['provider']) ?? def?.provider ?? '';
  final cron = jMap(jMap(r[4])['cron']);

  final rows = <Map<String, Object?>>[];
  for (final p in _known) {
    final o = options[p.id];
    if (p.kind == 'endpoint' && o == null) continue;
    final status = switch (p.kind) {
      'endpoint' => o!['authenticated'] == true ? 'connected' : 'unreachable',
      'key' => keys[p.keyName]?.isSet == true ? 'key_saved' : 'not_set_up',
      _ => signIns[p.id]?['logged_in'] == true ? 'signed_in' : 'not_signed_in',
    };
    rows.add({
      'id': p.id,
      'name': p.name,
      'kind': p.kind,
      'status': status,
      'keyName': p.keyName,
      'models': jStrings(o?['models']),
      'isDefault': p.id == defaultProvider,
    });
  }
  // Other providers Hermes already has working, so their models can be
  // picked. A local model server (a `providers:` entry) is an endpoint.
  for (final e in options.entries) {
    final o = e.value;
    if (_known.any((k) => k.id == e.key) ||
        o['authenticated'] != true ||
        o['source'] == 'canonical') {
      continue;
    }
    final endpoint = o['is_user_defined'] == true;
    rows.add({
      'id': e.key,
      'name': jStr(o['name']) ?? e.key,
      'kind': endpoint ? 'endpoint' : 'key',
      'status': endpoint ? 'connected' : 'key_saved',
      'keyName': null,
      'models': jStrings(o['models']),
      'isDefault': e.key == defaultProvider,
    });
  }
  final following = <String>[];
  final other = <Map<String, Object?>>[];
  for (final id in await botIds(ctx)) {
    final m = models[id];
    if (id == defaultBotId ||
        m == null ||
        m.model.isEmpty ||
        (m.model == def?.model && m.provider == def?.provider)) {
      following.add(id);
    } else {
      other.add({'botId': id, 'provider': m.provider, 'model': m.model});
    }
  }
  final cronModel = jStr(cron['model']) ?? '';
  return {
    'default': {
      'provider': defaultProvider,
      'model': defaultModel,
      'providerName':
          rows.firstWhere(
                (r) => r['id'] == defaultProvider,
                orElse: () => const {},
              )['name']
              as String? ??
          defaultProvider,
      'bots': following,
    },
    'scheduled': cronModel.isEmpty
        ? {'mode': 'default', 'provider': null, 'model': null}
        : {
            'mode': 'pinned',
            'provider': jText(cron['model_provider']),
            'model': cronModel,
          },
    'providers': rows,
    'botsOnOtherModel': other,
  };
}

/// Sets the default model; the bots that followed it keep following.
Future<void> setDefault(
  HermesContext ctx,
  String provider,
  String model,
) async {
  final models = await profileModels(ctx);
  final def = models[defaultBotId];
  final followers = [
    for (final id in await botIds(ctx))
      if (id != defaultBotId &&
          models[id] != null &&
          models[id]!.model.isNotEmpty &&
          models[id]!.model == def?.model &&
          models[id]!.provider == def?.provider)
        id,
  ];
  for (final id in [defaultBotId, ...followers]) {
    await ctx.rest.put(
      '/api/profiles/$id/model',
      bot: id,
      body: {'provider': provider, 'model': model},
    );
  }
}

/// `PUT /models/default`.
Future<HermesResponse> setDefaultModel(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final provider = jText(b['provider']);
  final model = jText(b['model']);
  if (provider == null || model == null) {
    throw _invalid('provider and model are required');
  }
  await setDefault(ctx, provider, model);
  return HermesResponse.json(await readModels(ctx));
}

/// `PUT /models/scheduled`: what scheduled tasks use when a task pins none
/// (`cron.model`, "" for the default), on every bot.
Future<HermesResponse> setScheduledModel(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final pinned = b['mode'] == 'pinned';
  final model = jText(b['model']);
  if (pinned && model == null) throw _invalid('a pinned model needs model');
  final cron = pinned
      ? {'model': model, 'model_provider': jStr(b['provider']) ?? ''}
      : {'model': '', 'model_provider': ''};
  for (final id in await botIds(ctx)) {
    await ctx.rest.put(
      '/api/config',
      bot: id,
      body: {
        'config': {'cron': cron},
      },
    );
  }
  return HermesResponse.json(await readModels(ctx));
}

/// `POST /models/providers/{provider}/sign-in`: starts Hermes's device-code
/// sign-in.
Future<HermesResponse> startProviderSignIn(
  HermesContext ctx,
  HermesRequest req,
) async {
  final provider = req.param('provider');
  if (!_signIn.contains(provider)) {
    throw const HermesProblem(
      404,
      'provider_not_found',
      'this provider has no sign-in from the app',
    );
  }
  final r = jMap(
    await ctx.rest.post(
      '/api/providers/oauth/$provider/start',
      bot: defaultBotId,
    ),
  );
  final sessionId = jStr(r['session_id']);
  final url = jStr(r['verification_url']);
  if (sessionId == null || url == null) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not start the sign-in',
    );
  }
  final poll = jNum(r['poll_interval']) ?? 5;
  return HermesResponse.json({
    'sessionId': sessionId,
    'userCode': jStr(r['user_code']),
    'verificationUrl': url,
    'expiresIn': jNum(r['expires_in']) ?? 900,
    'pollInterval': poll < 2 ? 2 : poll,
  }, status: 201);
}

/// `GET /models/providers/{provider}/sign-in/{sessionId}`.
Future<HermesResponse> pollProviderSignIn(
  HermesContext ctx,
  HermesRequest req,
) async {
  final provider = req.param('provider');
  final sessionId = req.param('sessionId');
  if (!_signIn.contains(provider)) {
    throw const HermesProblem(
      404,
      'provider_not_found',
      'this provider has no sign-in from the app',
    );
  }
  if (!RegExp(r'^[A-Za-z0-9_-]{4,200}$').hasMatch(sessionId)) {
    throw const HermesProblem(404, 'not_found', 'no such sign-in');
  }
  final r = jMap(
    await ctx.rest.get(
      '/api/providers/oauth/$provider/poll/$sessionId',
      bot: defaultBotId,
    ),
  );
  final status = jStr(r['status']) ?? 'error';
  const known = {'pending', 'approved', 'expired', 'error', 'cancelled'};
  return HermesResponse.json({
    'status': known.contains(status) ? status : 'error',
    'error': jStr(r['error_message']),
  });
}

/// `GET /keys`: the machine's keys (the default bot's `.env`), set or not.
Future<HermesResponse> listKeys(HermesContext ctx, HermesRequest req) async {
  final env = envStatus(await ctx.rest.get('/api/env', bot: defaultBotId));
  final rows = [
    for (final e in env.entries)
      if (!_notSettable.hasMatch(e.key) &&
          (e.value.isPassword || RegExp('KEY|TOKEN|SECRET').hasMatch(e.key)))
        {
          'name': e.key,
          'isSet': e.value.isSet,
          'description': e.value.description,
          'provider': e.value.provider,
          'url': e.value.url,
          'advanced': e.value.advanced,
        },
  ];
  rows.sort((a, b) {
    final s = (b['isSet']! as bool ? 1 : 0) - (a['isSet']! as bool ? 1 : 0);
    return s != 0 ? s : (a['name']! as String).compareTo(b['name']! as String);
  });
  return HermesResponse.json(rows);
}

void _checkKeyName(String name) {
  if (!_keyName.hasMatch(name) || _notSettable.hasMatch(name)) {
    throw _invalid('not a key the app may set');
  }
}

/// `PUT /keys/{name}`: written to every bot's `.env`.
Future<HermesResponse> setKey(HermesContext ctx, HermesRequest req) async {
  final name = req.param('name');
  _checkKeyName(name);
  final value = (jStr(req.jsonBody['value']) ?? '').trim();
  if (value.isEmpty ||
      value.length > 4096 ||
      value.contains(RegExp('[\r\n]'))) {
    throw _invalid('the key must be one line, up to 4096 characters');
  }
  for (final id in await botIds(ctx)) {
    await ctx.rest.put(
      '/api/env',
      bot: id,
      body: {'key': name, 'value': value, 'profile': id},
    );
  }
  return HermesResponse.json({'name': name, 'isSet': true});
}

/// `DELETE /keys/{name}`: from every bot's `.env`.
Future<HermesResponse> deleteKey(HermesContext ctx, HermesRequest req) async {
  final name = req.param('name');
  _checkKeyName(name);
  for (final id in await botIds(ctx)) {
    try {
      await ctx.rest.delete(
        '/api/env',
        bot: id,
        body: {'key': name, 'profile': id},
      );
    } on HermesHttpError catch (e) {
      if (e.status != 404) rethrow;
    }
  }
  return const HermesResponse.noContent();
}
