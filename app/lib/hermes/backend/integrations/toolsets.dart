import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import 'hermes_json.dart';

/// A bot's tools and who provides them (web search, browser, voice, speech
/// to text, image and video generation, X search, computer use): Hermes's
/// tool settings, per profile (`/api/tools/toolsets*?profile=<bot>`).
///
/// On and off is Hermes's own switch. It writes `platform_toolsets.cli`,
/// which is what a chat over `/api/ws` reads (the companion had to write the
/// API server's list instead). An old `agent.disabled_toolsets` entry
/// (every surface, written by the companion) is taken out when a tool is
/// turned back on, or it would stay off. Keys go to the bot's `.env`
/// through Hermes and come back as set or not.

/// Toolsets Hermes offers a choice of providers for (`TOOL_CATEGORIES` in
/// `hermes_cli/tools_config.py`).
const providerToolsets = {
  'web',
  'browser',
  'tts',
  'stt',
  'image_gen',
  'video_gen',
  'x_search',
  'computer_use',
};

final _toolset = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');
final _key = RegExp(r'^[A-Z][A-Z0-9_]{0,99}$');
final _setupKey = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');
const _slow = Duration(seconds: 30);

const _notFound = HermesProblem(
  404,
  'toolset_not_found',
  'no tool with this name',
);

Future<List<Obj>> _rows(HermesContext ctx, String bot) async => [
  for (final r in arr(
    await ctx.rest.get('/api/tools/toolsets', bot: bot, timeout: _slow),
  ))
    obj(r),
];

/// The bot and its toolset row, or 404.
Future<(String, Obj)> _known(HermesContext ctx, HermesRequest req) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final name = req.param('toolset');
  if (!_toolset.hasMatch(name)) throw _notFound;
  final row = (await _rows(
    ctx,
    bot,
  )).where((r) => str(r['name']) == name).firstOrNull;
  if (row == null) throw _notFound;
  return (bot, row);
}

/// `GET /bots/{id}/tools`.
Future<HermesResponse> listBotTools(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  return HermesResponse.json([
    for (final r in await _rows(ctx, bot))
      if (str(r['name']) case final name?)
        {
          'name': name,
          'label': str(r['label']) ?? name,
          'description': str(r['description']) ?? '',
          'enabled': isTrue(r['enabled']),
          'configured': isTrue(r['configured']),
          'hasProviders': providerToolsets.contains(name),
        },
  ]);
}

/// `PUT /bots/{id}/tools/{toolset}`: on or off for the bot.
Future<HermesResponse> setBotToolEnabled(
  HermesContext ctx,
  HermesRequest req,
) async {
  final (bot, _) = await _known(ctx, req);
  final name = req.param('toolset');
  final enabled = isTrue(req.jsonBody['enabled']);
  if (enabled) {
    final config = obj(await ctx.rest.get('/api/config', bot: bot));
    final disabled = strings(obj(config['agent'])['disabled_toolsets']);
    if (disabled.contains(name)) {
      await ctx.rest.put(
        '/api/config',
        bot: bot,
        body: {
          'config': {
            'agent': {
              'disabled_toolsets': [
                for (final t in disabled)
                  if (t != name) t,
              ],
            },
          },
        },
      );
    }
  }
  final res = obj(
    await ctx.rest.put(
      '/api/tools/toolsets/$name',
      bot: bot,
      body: {'enabled': enabled, 'profile': bot},
    ),
  );
  return HermesResponse.json({
    'enabled': enabled,
    'postSetupStarted': str(res['post_setup_started']),
  });
}

Map<String, Object?> _provider(Obj p, String toolset) {
  final status = str(p['status']);
  return {
    'name': str(p['name']) ?? '',
    'badge': str(p['badge']) ?? '',
    'tag': str(p['tag']) ?? '',
    'active': isTrue(p['is_active']),
    'status': switch (status) {
      'ready' || 'needs_keys' || 'needs_auth' || 'needs_setup' => status,
      _ => 'unknown',
    },
    'needsSubscription': isTrue(p['requires_nous_auth']),
    // Only `env_vars`: Hermes's env route refuses the others.
    'keys': [
      for (final e in arr(p['env_vars']).map(obj))
        if (text(e['key']) case final key?)
          {
            'key': key,
            'label': str(e['prompt']) ?? key,
            'url': str(e['url']),
            'set': isTrue(e['is_set']),
          },
    ],
    'postSetup': str(p['post_setup']),
    'webCapabilities': toolset == 'web'
        ? strings(p['capabilities'])
        : <String>[],
  };
}

/// `GET /bots/{id}/tools/{toolset}`: its providers (which is in use, what
/// each needs), and models to choose from.
Future<HermesResponse> getBotTool(HermesContext ctx, HermesRequest req) async {
  final (bot, row) = await _known(ctx, req);
  final name = req.param('toolset');
  final (config, models) = await (
    ctx.rest.get('/api/tools/toolsets/$name/config', bot: bot, timeout: _slow),
    ctx.rest
        .get('/api/tools/toolsets/$name/models', bot: bot, timeout: _slow)
        .then<Object?>((r) => r, onError: (Object _) => null),
  ).wait;
  final c = obj(config);
  final m = obj(models);
  return HermesResponse.json({
    'name': name,
    'label': str(row['label']) ?? name,
    'description': str(row['description']) ?? '',
    'activeProvider': str(c['active_provider']),
    'providers': [for (final p in arr(c['providers'])) _provider(obj(p), name)],
    'searchBackend': name == 'web' ? str(c['active_search_backend']) : null,
    'extractBackend': name == 'web' ? str(c['active_extract_backend']) : null,
    if (isTrue(m['has_models']))
      'models': {
        'current': str(m['current']),
        'default': str(m['default']),
        'options': [
          for (final x in arr(m['models']).map(obj))
            if (text(x['id']) case final id?)
              {
                'id': id,
                'name': str(x['display']) ?? id,
                'speed': str(x['speed']) ?? '',
                'price': str(x['price']) ?? '',
              },
        ],
      },
  });
}

/// Runs [change] for [bot], then, with [all], for every other bot (skipping
/// those Hermes says lack the tool: a plugin's tool only some bots have).
Future<void> _eachBot(
  HermesContext ctx,
  String bot,
  bool all,
  Future<void> Function(String b) change,
) async {
  await change(bot);
  if (!all) return;
  for (final b in await botIds(ctx)) {
    if (b == bot) continue;
    try {
      await change(b);
    } on HermesHttpError catch (e) {
      if (e.status != 400 && e.status != 404 && e.status != 422) rethrow;
    }
  }
}

/// `PUT /bots/{id}/tools/{toolset}/provider`: who provides the tool. Web
/// search can pick search and extract apart.
Future<HermesResponse> setBotToolProvider(
  HermesContext ctx,
  HermesRequest req,
) async {
  final (bot, _) = await _known(ctx, req);
  final name = req.param('toolset');
  final input = req.jsonBody;
  final provider = field(input, 'provider');
  if (provider.isEmpty || provider.length > 200) {
    throw invalid('provider is required');
  }
  final capability = str(input['capability']);
  if (capability != null && name != 'web') {
    throw invalid('only web search has separate search and extract providers');
  }
  var needsSubscription = false;
  await _eachBot(ctx, bot, isTrue(input['allBots']), (b) async {
    final res = obj(
      await ctx.rest.put(
        '/api/tools/toolsets/$name/provider',
        bot: b,
        body: {'provider': provider, 'profile': b, 'capability': ?capability},
      ),
    );
    if (b == bot) needsSubscription = isTrue(res['needs_nous_auth']);
  });
  return HermesResponse.json({
    'provider': provider,
    'needsSubscription': needsSubscription,
  });
}

/// `PUT /bots/{id}/tools/{toolset}/keys`: a provider's keys; an empty value
/// leaves a key as it is.
Future<HermesResponse> setBotToolKeys(
  HermesContext ctx,
  HermesRequest req,
) async {
  final (bot, _) = await _known(ctx, req);
  final name = req.param('toolset');
  final input = req.jsonBody;
  final env = <String, String>{};
  for (final MapEntry(:key, :value) in obj(input['values']).entries) {
    if (!_key.hasMatch(key)) {
      throw invalid(
        'not a key name: ${key.length > 40 ? key.substring(0, 40) : key}',
      );
    }
    final v = str(value) ?? '';
    if (v.length > 4096 || v.contains('\n') || v.contains('\r')) {
      throw invalid('$key must be one line, up to 4096 characters');
    }
    if (v.trim().isNotEmpty) env[key] = v.trim();
  }
  if (env.isEmpty) throw invalid('nothing to save');
  var set = <String, bool>{};
  await _eachBot(ctx, bot, isTrue(input['allBots']), (b) async {
    final res = obj(
      await ctx.rest.put(
        '/api/tools/toolsets/$name/env',
        bot: b,
        body: {'env': env, 'profile': b},
      ),
    );
    if (b == bot) {
      set = {
        for (final e in obj(res['is_set']).entries) e.key: e.value == true,
      };
    }
  });
  return HermesResponse.json({'set': set});
}

/// `PUT /bots/{id}/tools/{toolset}/model`: the model image or video
/// generation uses.
Future<HermesResponse> setBotToolModel(
  HermesContext ctx,
  HermesRequest req,
) async {
  final (bot, _) = await _known(ctx, req);
  final name = req.param('toolset');
  final input = req.jsonBody;
  final model = field(input, 'model');
  if (model.isEmpty || model.length > 200) throw invalid('model is required');
  await _eachBot(ctx, bot, isTrue(input['allBots']), (b) async {
    await ctx.rest.put(
      '/api/tools/toolsets/$name/model',
      bot: b,
      body: {'model': model, 'profile': b},
    );
  });
  return const HermesResponse.noContent();
}

/// `POST /bots/{id}/tools/{toolset}/setup`: starts a provider's install (a
/// local browser, a voice model).
Future<HermesResponse> startBotToolSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final (bot, _) = await _known(ctx, req);
  final name = req.param('toolset');
  final key = field(req.jsonBody, 'key');
  if (!_setupKey.hasMatch(key)) throw invalid('not a setup step');
  await ctx.rest.post(
    '/api/tools/toolsets/$name/post-setup',
    bot: bot,
    body: {'key': key, 'profile': bot},
    timeout: _slow,
  );
  return HermesResponse.json(await _setupStatus(ctx), status: 202);
}

/// `GET /bots/{id}/tools/{toolset}/setup`: whether the install still runs,
/// and the end of its output.
Future<HermesResponse> getBotToolSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  await requireBot(ctx, req.param('id'));
  if (!_toolset.hasMatch(req.param('toolset'))) throw _notFound;
  return HermesResponse.json(await _setupStatus(ctx));
}

Future<Map<String, Object?>> _setupStatus(HermesContext ctx) async {
  final res = obj(
    await ctx.rest.get(
      '/api/actions/tools-post-setup/status',
      query: {'lines': 40},
    ),
  );
  final lines = strings(res['lines']);
  return {
    'running': isTrue(res['running']),
    'exitCode': intOf(res['exit_code']),
    'lines': [
      for (final l in lines.skip(lines.length > 20 ? lines.length - 20 : 0))
        redact(l) ?? '',
    ],
  };
}
