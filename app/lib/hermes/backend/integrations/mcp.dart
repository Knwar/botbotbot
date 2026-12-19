import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'hermes_json.dart';

/// MCP servers. They live in each bot's own config (a Hermes profile), so
/// the app's list merges them by name and says which bots have each one,
/// and adding one writes it to the bots asked for. Secrets (a bearer token,
/// a server's env values) go to Hermes and never come back.
///
/// Signing in (OAuth) is Hermes's own flow: Hermes builds the return address
/// from the address the phone used (or its `dashboard.public_url`), and its
/// callback page (`/api/mcp/oauth/callback/<name>`) needs no sign-in. So the
/// phone's browser lands on Hermes itself, and the app follows the flow's
/// state until it is approved.

final _serverName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$');
final _envKey = RegExp(r'^[A-Za-z_][A-Za-z0-9_]{0,99}$');
final _flowId = RegExp(r'^[A-Za-z0-9_-]{8,128}$');

/// Well-known remote MCP servers, offered as a starting point. Hermes 1.0.3
/// removed its own catalog (`GET /api/mcp/catalog` is empty), so the app
/// keeps this short list; adding one is the same as adding a custom server.
const mcpSuggestions = <Map<String, Object?>>[
  {
    'id': 'github',
    'name': 'GitHub',
    'description': 'Repositories, issues and pull requests. Needs a personal access token.',
    'url': 'https://api.githubcopilot.com/mcp/',
    'auth': 'header',
    'docsUrl': 'https://github.com/github/github-mcp-server',
  },
  {
    'id': 'linear',
    'name': 'Linear',
    'description':
        'Issues, projects and cycles. Sign in with your Linear account.',
    'url': 'https://mcp.linear.app/mcp',
    'auth': 'oauth',
    'docsUrl': 'https://linear.app/docs/mcp',
  },
  {
    'id': 'notion',
    'name': 'Notion',
    'description':
        'Pages and databases in your workspace. Sign in with Notion.',
    'url': 'https://mcp.notion.com/mcp',
    'auth': 'oauth',
    'docsUrl': 'https://developers.notion.com/docs/mcp',
  },
  {
    'id': 'sentry',
    'name': 'Sentry',
    'description': 'Errors, issues and releases. Sign in with Sentry.',
    'url': 'https://mcp.sentry.dev/mcp',
    'auth': 'oauth',
    'docsUrl': 'https://docs.sentry.io/product/sentry-mcp/',
  },
  {
    'id': 'context7',
    'name': 'Context7',
    'description': 'Up-to-date documentation for libraries and frameworks. No account needed.',
    'url': 'https://mcp.context7.com/mcp',
    'auth': 'none',
    'docsUrl': 'https://github.com/upstash/context7',
  },
  {
    'id': 'deepwiki',
    'name': 'DeepWiki',
    'description':
        'Ask questions about public GitHub repositories. No account needed.',
    'url': 'https://mcp.deepwiki.com/mcp',
    'auth': 'none',
    'docsUrl': 'https://docs.devin.ai/work-with-devin/deepwiki-mcp',
  },
  {
    'id': 'huggingface',
    'name': 'Hugging Face',
    'description': 'Models, datasets and Spaces on the Hub.',
    'url': 'https://huggingface.co/mcp',
    'auth': 'none',
    'docsUrl': 'https://huggingface.co/settings/mcp',
  },
];

/// `GET /mcp-catalog`.
Future<HermesResponse> listMcpCatalog(
  HermesContext ctx,
  HermesRequest req,
) async => HermesResponse.json([
  for (final s in mcpSuggestions) {...s, 'transport': 'http'},
]);

Future<List<Obj>> _serversOf(HermesContext ctx, String bot) async => [
  for (final s in arr(
    obj(await ctx.rest.get('/api/mcp/servers', bot: bot))['servers'],
  ))
    obj(s),
];

/// A server's URL as the app may see it: no credentials, no query (tokens
/// hide there).
String? safeUrl(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final u = Uri.tryParse(raw);
  if (u == null || !u.hasScheme || u.host.isEmpty) return null;
  return '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}${u.path}';
}

List<String>? _names(Object? x) => x is List ? strings(x) : null;

/// `GET /mcp-servers`.
Future<HermesResponse> listMcpServers(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bots = await botIds(ctx);
  final lists = await Future.wait(
    bots.map((b) async => (b, await _serversOf(ctx, b))),
  );
  final merged = <String, Map<String, Object?>>{};
  for (final (bot, servers) in lists) {
    for (final s in servers) {
      final name = str(s['name']);
      if (name == null) continue;
      final m = merged.putIfAbsent(name, () {
        final tools = s['tools'];
        final filter = obj(tools);
        final auth = str(s['auth']);
        return {
          'name': name,
          'transport': str(s['transport']),
          'description': str(s['description']),
          'enabledFor': <String>[],
          'installedFor': <String>[],
          'tools': tools is List ? tools.length : intOf(tools),
          'url': safeUrl(str(s['url'])),
          'command': str(s['command']),
          'auth': auth == 'oauth' || auth == 'header' ? auth : 'none',
          'source': str(s['source']) == 'plugin' ? 'plugin' : 'config',
          'plugin': str(s['plugin']),
          'toolsInclude': _names(filter['include']),
          'toolsExclude': _names(filter['exclude']),
        };
      });
      (m['installedFor']! as List<String>).add(bot);
      if (s['enabled'] != false) (m['enabledFor']! as List<String>).add(bot);
    }
  }
  return HermesResponse.json(
    merged.values.toList()
      ..sort((a, b) => (a['name']! as String).compareTo(b['name']! as String)),
  );
}

/// `POST /mcp-servers`: adds a server to each bot asked for (all when none);
/// none may have one by that name yet.
Future<HermesResponse> addMcpServer(
  HermesContext ctx,
  HermesRequest req,
) async {
  final input = req.jsonBody;
  final name = field(input, 'name');
  if (!_serverName.hasMatch(name)) {
    throw invalid('a server name is letters, digits, - and _');
  }
  final url = field(input, 'url');
  final command = field(input, 'command');
  if (url.isEmpty == command.isEmpty) {
    throw invalid(
      'give a URL (remote server) or a command (local server), not both',
    );
  }
  final auth = str(input['auth']) ?? 'none';
  final token = field(input, 'bearerToken');
  final body = <String, Object?>{'name': name};
  if (url.isNotEmpty) {
    final parsed = Uri.tryParse(url);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      throw invalid('not a URL');
    }
    if (parsed.scheme != 'https' && parsed.scheme != 'http') {
      throw invalid('the URL must be http or https');
    }
    body['url'] = url;
    body['auth'] = auth;
    if (auth == 'header') {
      if (token.isEmpty) throw invalid('this server needs a token');
      body['bearer_token'] = token;
    } else if (token.isNotEmpty) {
      throw invalid('a token is only for servers that use one');
    }
  } else {
    if (auth != 'none') {
      throw invalid(
        'local servers take keys as environment values, not sign-in',
      );
    }
    body['command'] = command;
    body['args'] = [
      for (final a in strings(input['args']))
        if (a.trim().isNotEmpty) a.trim(),
    ];
    final env = <String, String>{};
    for (final MapEntry(:key, :value) in obj(input['env']).entries) {
      if (!_envKey.hasMatch(key)) {
        throw invalid(
          'not an environment name: '
          '${key.length > 40 ? key.substring(0, 40) : key}',
        );
      }
      env[key] = str(value) ?? '';
    }
    body['env'] = env;
  }
  final bots = await botsFor(ctx, input['bots']);
  final taken = [
    for (final b in bots)
      if ((await _serversOf(ctx, b)).any((s) => str(s['name']) == name)) b,
  ];
  if (taken.isNotEmpty) {
    throw HermesProblem(
      409,
      'mcp_server_exists',
      'a server named $name is already there (${taken.join(', ')})',
    );
  }
  final added = <String>[];
  for (final b in bots) {
    await ctx.rest.post(
      '/api/mcp/servers',
      bot: b,
      body: {...body, 'profile': b},
      timeout: const Duration(seconds: 30),
    );
    added.add(b);
  }
  return HermesResponse.json({
    'added': added,
    'restartRequired': true,
  }, status: 201);
}

/// `PUT /mcp-servers/{name}`: on or off for the bots asked for; a bot without
/// the server has nothing to switch.
Future<HermesResponse> setMcpServer(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  final body = req.jsonBody;
  for (final b in await botsFor(ctx, body['bots'])) {
    try {
      await ctx.rest.put(
        '/api/mcp/servers/${Uri.encodeComponent(name)}/enabled',
        bot: b,
        body: {'enabled': isTrue(body['enabled']), 'profile': b},
      );
    } on HermesHttpError catch (e) {
      if (e.status != 404) rethrow;
    }
  }
  return const HermesResponse.json({'restartRequired': true});
}

/// `DELETE /mcp-servers/{name}`: from one bot (`?bot=`), or from every bot
/// that has it.
Future<HermesResponse> removeMcpServer(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  final bot = req.queryParam('bot');
  final bots = await botsFor(ctx, bot == null ? null : [bot]);
  var removed = 0;
  for (final b in bots) {
    try {
      await ctx.rest.delete(
        '/api/mcp/servers/${Uri.encodeComponent(name)}',
        bot: b,
      );
      removed++;
    } on HermesHttpError catch (e) {
      if (e.status != 404) rethrow;
    }
  }
  if (removed == 0) {
    throw const HermesProblem(
      404,
      'mcp_server_not_found',
      'no MCP server with this name',
    );
  }
  return const HermesResponse.json({'restartRequired': true});
}

/// `POST /mcp-servers/{name}/test`: connects (or reads the live server) and
/// lists its tools.
Future<HermesResponse> testMcpServer(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  final bot = (await requireBot(ctx, req.queryParam('bot') ?? defaultBotId)).id;
  final res = obj(
    await ctx.rest.post(
      '/api/mcp/servers/${Uri.encodeComponent(name)}/test',
      bot: bot,
      timeout: const Duration(seconds: 45),
    ),
  );
  final error = str(res['error']);
  return HermesResponse.json({
    'ok': isTrue(res['ok']),
    'error': error == null
        ? null
        : redact(error.length > 300 ? error.substring(0, 300) : error),
    'tools': [
      for (final t in arr(res['tools']))
        if ((t is String ? t : str(obj(t)['name'])) case final n?
            when n.isNotEmpty)
          n,
    ],
  });
}

/// `PUT /mcp-servers/{name}/tools`: `include` (only these) or `exclude` (all
/// but these); both null is every tool.
Future<HermesResponse> setMcpServerTools(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  final input = req.jsonBody;
  final body = <String, Object?>{
    if (input['include'] is List)
      'include': {...strings(input['include'])}.toList(),
    if (input['exclude'] is List)
      'exclude': {...strings(input['exclude'])}.toList(),
  };
  for (final b in await botsFor(ctx, input['bots'])) {
    try {
      await ctx.rest.put(
        '/api/mcp/servers/${Uri.encodeComponent(name)}/tools',
        bot: b,
        body: {...body, 'profile': b},
      );
    } on HermesHttpError catch (e) {
      if (e.status != 404) rethrow;
    }
  }
  return const HermesResponse.json({'restartRequired': true});
}

Map<String, Object?> _flow(Obj res, String bot) {
  final status = str(res['status']);
  return {
    'flowId': str(res['flow_id']) ?? '',
    'bot': bot,
    'status': switch (status) {
      'authorization_required' || 'approved' || 'error' => status,
      _ => 'starting',
    },
    'authorizationUrl': str(res['authorization_url']),
    'error': redact(str(res['error'])),
  };
}

/// The return address the companion once wrote into a server's config
/// (`oauth.redirect_uri`), which no longer leads anywhere.
bool _companionCallback(String? uri, String name) =>
    uri != null &&
    uri.endsWith('/mcp-servers/${Uri.encodeComponent(name)}/oauth-callback');

/// `POST /mcp-servers/{name}/sign-in`: starts Hermes's sign-in for a server
/// that uses OAuth. A return address the companion left in the server's
/// config is cleared first, so Hermes uses its own callback again.
Future<HermesResponse> startMcpSignIn(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  final asked = req.body is Map ? str(req.jsonBody['bot']) : null;
  final bot = (await requireBot(ctx, asked ?? defaultBotId)).id;
  final server = (await _serversOf(
    ctx,
    bot,
  )).where((s) => str(s['name']) == name).firstOrNull;
  if (server == null) {
    throw const HermesProblem(
      404,
      'mcp_server_not_found',
      'this bot has no MCP server with this name',
    );
  }
  if (str(server['source']) != 'plugin') {
    final cfg = obj(
      obj(
        obj(await ctx.rest.get('/api/config', bot: bot))['mcp_servers'],
      )[name],
    );
    if (_companionCallback(str(obj(cfg['oauth'])['redirect_uri']), name)) {
      await ctx.rest.put(
        '/api/config',
        bot: bot,
        body: {
          'config': {
            'mcp_servers': {
              name: {
                'oauth': {'redirect_uri': ''},
              },
            },
          },
        },
      );
    }
  }
  final res = obj(
    await ctx.rest.post(
      '/api/mcp/servers/${Uri.encodeComponent(name)}/auth',
      bot: bot,
      timeout: const Duration(seconds: 45),
    ),
  );
  if (str(res['flow_id']) == null) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not start the sign-in',
    );
  }
  return HermesResponse.json(_flow(res, bot), status: 201);
}

String _checkFlow(HermesRequest req) {
  checkName(req.param('name'));
  final flowId = req.param('flowId');
  if (!_flowId.hasMatch(flowId)) {
    throw const HermesProblem(404, 'not_found', 'no such sign-in');
  }
  return flowId;
}

/// `GET /mcp-servers/{name}/sign-in/{flowId}`.
Future<HermesResponse> getMcpSignIn(
  HermesContext ctx,
  HermesRequest req,
) async {
  final flowId = _checkFlow(req);
  final bot = (await requireBot(ctx, req.queryParam('bot') ?? defaultBotId)).id;
  final res = obj(await ctx.rest.get('/api/mcp/oauth/flows/$flowId', bot: bot));
  final server = str(res['server_name']);
  if (server != null && server != req.param('name')) {
    throw const HermesProblem(404, 'not_found', 'no such sign-in');
  }
  return HermesResponse.json(_flow(res, bot));
}

/// `DELETE /mcp-servers/{name}/sign-in/{flowId}`.
Future<HermesResponse> cancelMcpSignIn(
  HermesContext ctx,
  HermesRequest req,
) async {
  final flowId = _checkFlow(req);
  final bot = (await requireBot(ctx, req.queryParam('bot') ?? defaultBotId)).id;
  await ctx.rest.delete('/api/mcp/oauth/flows/$flowId', bot: bot);
  return const HermesResponse.noContent();
}
