import 'dart:math';

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../handlers/bots_handler.dart';
import '../hermes_backend.dart';
import '../models/endpoints_handlers.dart' show copyEndpointsTo;
import 'appearance_handlers.dart';
import 'bot_meta.dart';
import 'bot_plugins.dart';
import 'hermes_json.dart';

/// The bot calls answered from Hermes (A2 and A14 of the design): making,
/// changing, cloning and deleting bots (Hermes profiles), their setup,
/// persona and memories, and how they look.
const botsHandlers = <String, HermesHandler>{
  'POST /bots': createBot,
  'PATCH /bots/{id}': updateBot,
  'DELETE /bots/{id}': deleteBot,
  'POST /bots/{id}/duplicate': duplicateBot,
  'GET /bots/{id}/setup': getBotSetup,
  'PATCH /bots/{id}/setup': updateBotSetup,
  'GET /bots/{id}/persona': getBotPersona,
  'PUT /bots/{id}/persona': putBotPersona,
  'GET /bots/{id}/memories': listBotMemories,
  'PUT /bots/{id}/memories': updateBotMemory,
  'DELETE /bots/{id}/memories': deleteBotMemory,
  ...appearanceHandlers,
};

/// The tools the New bot screen offers, by Hermes toolset name. The app
/// shows its own words for each; the contract's `label` is the name.
const botToolsets = ['web', 'browser', 'memory', 'file', 'terminal'];

final _hex = RegExp(r'^#[0-9A-Fa-f]{6}$');
final _face = RegExp(r'^(face:[a-z]+|https://\S{1,500})$');
final _memoryId = RegExp(r'^memory:(memory|profile):\d+(:[A-Za-z0-9]*)?$');

bool? _flag(Object? v) => v is bool ? v : null;

HermesProblem _invalid(String detail) =>
    HermesProblem(400, 'validation_failed', detail);

/// A random seed for a new bot's generated picture.
String randomSeed() {
  final r = Random.secure();
  return [
    for (var i = 0; i < 6; i++)
      r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

void _checkLooks(Map<String, Object?> b) {
  final color = b['color'];
  if (color != null && (color is! String || !_hex.hasMatch(color))) {
    throw _invalid('color must look like #RRGGBB');
  }
  final avatar = b['avatar'];
  if (avatar != null && (avatar is! String || !_face.hasMatch(avatar))) {
    throw _invalid('avatar must be face:<name> or an https URL');
  }
  if (b.containsKey('displayName') && jText(b['displayName']) == null) {
    throw _invalid('displayName must not be empty');
  }
}

List<String>? _toolsets(Object? v) {
  if (v == null) return null;
  final names = botToolsets.toSet();
  final out = <String>[];
  for (final t in jList(v)) {
    if (t is! String || !names.contains(t)) throw _invalid('unknown tool: $t');
    out.add(t);
  }
  return out;
}

/// Tools off are `agent.disabled_toolsets` (every surface, Hermes's other
/// defaults kept); "Message other bots" is `agent.bot_mode_protocol`.
Future<void> _setTools(
  HermesContext ctx,
  String bot,
  List<String>? toolsets,
  bool? messageOtherBots,
) async {
  final agent = <String, Object?>{};
  if (toolsets != null) {
    final cfg = jMap(await ctx.rest.get('/api/config', bot: bot));
    final names = botToolsets.toSet();
    final others = [
      for (final t in jStrings(jMap(cfg['agent'])['disabled_toolsets']))
        if (!names.contains(t)) t,
    ];
    agent['disabled_toolsets'] = [
      ...others,
      for (final t in botToolsets)
        if (!toolsets.contains(t)) t,
    ];
  }
  if (messageOtherBots != null) agent['bot_mode_protocol'] = messageOtherBots;
  if (agent.isEmpty) return;
  await ctx.rest.put(
    '/api/config',
    bot: bot,
    body: {
      'config': {'agent': agent},
    },
  );
}

/// The bot's name also as the desktop app's bot title (`ui_meta.hermes-bots`),
/// which marks it as a managed bot ("Message other bots" needs that).
Future<void> _setTitle(HermesContext ctx, String bot, String title) =>
    updateUiMeta(ctx, bot, (v) => v['title'] = title, key: 'hermes-bots');

/// `POST /bots`: a new Hermes profile (`POST /api/profiles`; a clone with
/// `cloneFrom`), its tools, our settings, the connector and our plugin.
Future<HermesResponse> createBot(HermesContext ctx, HermesRequest req) async =>
    HermesResponse.json(await _create(ctx, req.jsonBody), status: 201);

Future<Map<String, Object?>> _create(
  HermesContext ctx,
  Map<String, Object?> b,
) async {
  final rawId = jStr(b['id']) ?? '';
  // Hermes's profile names are lower case.
  final id = rawId.toLowerCase();
  if (!botIdPattern.hasMatch(id) || id == defaultBotId) {
    throw _invalid(
      'id must be letters, digits, - and _ (up to 64), and not "default"',
    );
  }
  _checkLooks(b);
  final displayName = jText(b['displayName']);
  if (displayName == null) throw _invalid('displayName must not be empty');
  final toolsets = _toolsets(b['toolsets']);
  final cloneFrom = jText(b['cloneFrom']);
  final rows = await profileRows(ctx);
  if (rows.containsKey(id)) {
    throw const HermesProblem(
      409,
      'bot_exists',
      'a bot with this ID already exists',
    );
  }
  if (cloneFrom != null && !rows.containsKey(cloneFrom)) {
    throw const HermesProblem(404, 'bot_not_found');
  }
  final main = jMap(await ctx.rest.get('/api/config', bot: defaultBotId));
  if (jMap(main['gateway'])['multiplex_profiles'] == false) {
    throw const HermesProblem(
      409,
      'hermes_single_profile',
      'This Hermes serves only its main bot to apps. Turn on '
          'gateway.multiplex_profiles in its config.yaml, restart it, then '
          'add bots.',
    );
  }
  final model = jText(b['model']);
  final provider = jText(b['modelProvider']);
  final soul = jText(b['soul']) == null ? null : b['soul'];
  await ctx.rest.post(
    '/api/profiles',
    body: {
      'name': id,
      'description': ?jText(b['description']),
      'soul': ?soul,
      'clone_from': ?cloneFrom,
      'model': ?model,
      if (model != null && provider != null) 'provider': provider,
    },
    timeout: const Duration(seconds: 60),
  );
  forgetAvatar(ctx, id);
  if (cloneFrom == null) {
    // A fresh profile has none of the machine's local model servers.
    try {
      await copyEndpointsTo(ctx, id);
    } on HermesException {
      // The bot still works on the default model; servers can be added later.
    }
  }
  await _setTools(ctx, id, toolsets, _flag(b['messageOtherBots']));
  final seed = jText(b['avatarSeed']);
  await updateUiMeta(ctx, id, (m) {
    m
      ..clear()
      ..['displayName'] = displayName
      ..['color'] = jStr(b['color']) ?? defaultBotColor(id)
      ..['avatarSeed'] = seed != null && seed.length <= 64 ? seed : randomSeed()
      ..['hidden'] = false
      ..['background'] = {'kind': 'none'}
      ..['chats'] = <Object?>[];
    final role = jText(b['role']);
    if (role != null) m['role'] = role;
    final face = jStr(b['avatar']);
    if (face != null) m['avatar'] = face;
  });
  await _setTitle(ctx, id, displayName);
  try {
    await ensureBotPlugins(ctx, id, from: cloneFrom ?? defaultBotId);
  } on HermesException {
    // Shown on the "Your Hermes" screen (bots that are not ready).
  }
  return readBot(ctx, id);
}

/// `POST /bots/{id}/duplicate`: a clone of the bot (persona, skills,
/// memory, keys and plugins; Hermes leaves out its chat-app connections
/// and the connector's pairing), with its role, colour and face.
Future<HermesResponse> duplicateBot(
  HermesContext ctx,
  HermesRequest req,
) async {
  final from = req.param('id');
  final source = botMetaOf(await profileRow(ctx, from));
  final b = req.jsonBody;
  return HermesResponse.json(
    await _create(ctx, {
      'id': b['id'],
      'displayName': b['displayName'],
      'role': ?jText(source['role']),
      'color': ?jStr(source['color']),
      'avatar': ?jStr(source['avatar']),
      'cloneFrom': from,
    }),
    status: 201,
  );
}

/// `PATCH /bots/{id}`: name, role, colour, face, hidden (all ours, in
/// `ui_meta.botbotbot`; the name also as the desktop app's bot title).
Future<HermesResponse> updateBot(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final b = req.jsonBody;
  _checkLooks(b);
  await updateUiMeta(ctx, bot, (m) {
    if (b.containsKey('displayName')) {
      m['displayName'] = jText(b['displayName']);
    }
    if (b['color'] is String) m['color'] = b['color'];
    if (b.containsKey('role')) {
      final role = jText(b['role']);
      role == null ? m.remove('role') : m['role'] = role;
    }
    if (b.containsKey('avatar')) {
      final face = jStr(b['avatar']);
      face == null || face.isEmpty ? m.remove('avatar') : m['avatar'] = face;
    }
    if (b['hidden'] is bool) m['hidden'] = b['hidden'];
  });
  final name = jText(b['displayName']);
  if (name != null) await _setTitle(ctx, bot, name);
  return HermesResponse.json(await readBot(ctx, bot));
}

/// `DELETE /bots/{id}`: the Hermes profile, with everything in its folder
/// (memory, skills, keys, our photos and config revisions).
Future<HermesResponse> deleteBot(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  if (bot == defaultBotId) {
    throw const HermesProblem(
      409,
      'bot_is_default',
      'the main Hermes bot cannot be deleted',
    );
  }
  await requireBot(ctx, bot);
  await ctx.rest.send(
    'DELETE',
    '/api/profiles/$bot',
    bot: bot,
    timeout: const Duration(seconds: 60),
  );
  forgetAvatar(ctx, bot);
  return const HermesResponse.noContent();
}

Future<Object?> _orNull(Future<Object?> f) async {
  try {
    return await f;
  } on HermesHttpError {
    return null;
  }
}

/// `GET /bots/{id}/setup`: the Bot profile screen's model, tools and counts.
Future<HermesResponse> getBotSetup(
  HermesContext ctx,
  HermesRequest req,
) async => HermesResponse.json(await _setup(ctx, req.param('id')));

Future<Map<String, Object?>> _setup(HermesContext ctx, String bot) async {
  final botJsonF = readBot(ctx, bot);
  final results = await Future.wait<Object?>([
    profileModels(ctx),
    ctx.rest.get('/api/config', bot: bot),
    _orNull(ctx.rest.get('/api/cron/jobs', bot: bot)),
    _orNull(
      ctx.rest.get(
        '/api/profiles/sessions',
        query: {'profile': bot, 'limit': 0, 'exclude_sources': 'cron'},
      ),
    ),
    _orNull(ctx.rest.get('/api/learning/graph', bot: bot)),
    _orNull(ctx.rest.get('/api/skills', bot: bot)),
    _orNull(ctx.rest.get('/api/mcp/servers', bot: bot)),
  ]);
  final models = results[0]! as Map<String, ProfileModel>;
  final agent = jMap(jMap(results[1])['agent']);
  final jobs = results[2];
  final sessions = jMap(results[3]);
  final memories = jList(jMap(results[4])['memory']);
  final skills = jMaps(results[5]);
  final mcp = jMaps(jMap(results[6])['servers']);
  const none = (provider: '', model: '', description: '');
  final own = models[bot] ?? none;
  final def = models[defaultBotId] ?? none;
  // A profile with no model of its own runs on the default's.
  final effective = own.model.isEmpty ? def : own;
  final disabled = jStrings(agent['disabled_toolsets']).toSet();
  return {
    'bot': await botJsonF,
    'description': own.description,
    'model': {
      'provider': effective.provider,
      'model': effective.model,
      'followsDefault':
          bot == defaultBotId ||
          (effective.provider == def.provider && effective.model == def.model),
    },
    'toolsets': [
      for (final t in botToolsets)
        {
          'name': t,
          'label': t,
          'enabled': !disabled.contains(t),
        },
    ],
    'messageOtherBots': agent['bot_mode_protocol'] != false,
    'counts': {
      'tasks': jobs is List ? jobs.length : jList(jMap(jobs)['jobs']).length,
      'threads': jNum(sessions['total'])?.toInt() ?? 0,
      'memories': memories.length,
    },
    'skillsOn': skills.where((s) => s['enabled'] == true).length,
    'mcpServers': mcp.where((s) => s['enabled'] != false).length,
  };
}

/// `PATCH /bots/{id}/setup`: description, model (null: the default's),
/// tools, "Message other bots".
Future<HermesResponse> updateBotSetup(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final b = req.jsonBody;
  final toolsets = _toolsets(b['toolsets']);
  await requireBot(ctx, bot);
  if (b['description'] is String) {
    await ctx.rest.put(
      '/api/profiles/$bot/description',
      bot: bot,
      body: {'description': b['description']},
    );
  }
  if (b.containsKey('model')) {
    var model = jText(b['model']);
    var provider = jStr(b['modelProvider']) ?? '';
    if (model == null) {
      final def = (await profileModels(ctx))[defaultBotId];
      if (def == null || def.model.isEmpty) {
        throw const HermesProblem(
          409,
          'no_default_model',
          'Hermes has no default model to follow',
        );
      }
      model = def.model;
      provider = def.provider;
    }
    await ctx.rest.put(
      '/api/profiles/$bot/model',
      bot: bot,
      body: {'provider': provider, 'model': model},
    );
  }
  await _setTools(ctx, bot, toolsets, _flag(b['messageOtherBots']));
  return HermesResponse.json(await _setup(ctx, bot));
}

/// `GET /bots/{id}/persona`: the bot's SOUL.md.
Future<HermesResponse> getBotPersona(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  await requireBot(ctx, bot);
  final r = jMap(await ctx.rest.get('/api/profiles/$bot/soul', bot: bot));
  return HermesResponse.json({'content': jStr(r['content']) ?? ''});
}

/// `PUT /bots/{id}/persona`.
Future<HermesResponse> putBotPersona(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final content = jStr(req.jsonBody['content']);
  if (content == null) throw _invalid('content is required');
  await requireBot(ctx, bot);
  await ctx.rest.put(
    '/api/profiles/$bot/soul',
    bot: bot,
    body: {'content': content},
  );
  return HermesResponse.json({'content': content});
}

/// `GET /bots/{id}/memories`: the bot's built-in memory (MEMORY.md, then
/// USER.md, from `/api/learning/graph`), with Hermes's node ids for edits.
Future<HermesResponse> listBotMemories(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  await requireBot(ctx, bot);
  final graph = jMap(await ctx.rest.get('/api/learning/graph', bot: bot));
  final out = <Map<String, Object?>>[];
  for (final (i, m) in jMaps(graph['memory']).indexed) {
    final source = m['source'] == 'profile' ? 'profile' : 'memory';
    out.add({
      'id': 'memory:$source:$i:${jStr(m['fingerprint']) ?? ''}',
      'about': source == 'profile' ? 'user' : 'bot',
      'title': jStr(m['title']) ?? '',
      'body': jStr(m['body']) ?? '',
      'updatedAt': isoOfSeconds(m['timestamp']),
    });
  }
  return HermesResponse.json(out);
}

/// `PUT /bots/{id}/memories`: rewrites one entry (`PUT /api/learning/node`).
Future<HermesResponse> updateBotMemory(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final b = req.jsonBody;
  final id = jStr(b['id']) ?? '';
  final content = jText(b['content']);
  if (!_memoryId.hasMatch(id)) throw _invalid('not a memory id');
  if (content == null) throw _invalid('content is required');
  await requireBot(ctx, bot);
  await ctx.rest.put(
    '/api/learning/node',
    bot: bot,
    body: {'id': id, 'content': b['content'], 'profile': bot},
  );
  return const HermesResponse.noContent();
}

/// `DELETE /bots/{id}/memories?memoryId=`: forgets one entry.
Future<HermesResponse> deleteBotMemory(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final id = req.queryParam('memoryId') ?? '';
  if (!_memoryId.hasMatch(id)) throw _invalid('not a memory id');
  await requireBot(ctx, bot);
  await ctx.rest.delete(
    '/api/learning/node',
    bot: bot,
    body: {'id': id, 'profile': bot},
  );
  return const HermesResponse.noContent();
}
