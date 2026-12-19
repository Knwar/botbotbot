import 'dart:convert';

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'hermes_json.dart';

/// Hermes's agent plugins. They install into the machine's main home
/// (Hermes installs there whatever profile asks) and are switched on per bot
/// in the bot's own config (`plugins.enabled` / `plugins.disabled`): the
/// dashboard's own switch has no profile selector. Changes need a gateway
/// restart.

/// `GET /plugins`: every plugin, and the bots that have it on.
Future<HermesResponse> listPlugins(HermesContext ctx, HermesRequest req) async {
  final bots = await botIds(ctx);
  final (hub, configs) = await (
    ctx.rest.get('/api/dashboard/plugins/hub', bot: defaultBotId),
    Future.wait(
      bots.map(
        (b) async =>
            (b, obj(obj(await ctx.rest.get('/api/config', bot: b))['plugins'])),
      ),
    ),
  ).wait;
  return HermesResponse.json([
    for (final p in arr(obj(hub)['plugins']).map(obj))
      if (!isTrue(p['user_hidden']) && str(p['removed_reason']) == null)
        _plugin(p, configs),
  ]);
}

Map<String, Object?> _plugin(Obj p, List<(String, Obj)> configs) {
  final name = str(p['name']) ?? '';
  final defaultOn = str(p['runtime_status']) == 'enabled';
  return {
    'name': name,
    'description': str(p['description']) ?? '',
    'version': str(p['version']),
    'source': str(p['source']),
    'enabledFor': [
      for (final (bot, cfg) in configs)
        if (arr(cfg['enabled']).contains(name) ||
            (!arr(cfg['disabled']).contains(name) && defaultOn))
          bot,
    ],
    'needsAuth': isTrue(p['auth_required']),
    'canRemove': isTrue(p['can_remove']),
    'canUpdate': isTrue(p['can_update_git']),
  };
}

/// `PUT /plugins/{name}`: on or off for the bots asked for (all when none).
Future<HermesResponse> setPlugin(HermesContext ctx, HermesRequest req) async {
  final name = req.param('name');
  checkName(name);
  final body = req.jsonBody;
  final on = isTrue(body['enabled']);
  for (final b in await botsFor(ctx, body['bots'])) {
    final cfg = obj(obj(await ctx.rest.get('/api/config', bot: b))['plugins']);
    final enabled = {...strings(cfg['enabled'])};
    final disabled = {...strings(cfg['disabled'])};
    if (on) {
      enabled.add(name);
      disabled.remove(name);
    } else {
      disabled.add(name);
      enabled.remove(name);
    }
    await ctx.rest.put(
      '/api/config',
      bot: b,
      body: {
        'config': {
          'plugins': {
            'enabled': [...enabled],
            'disabled': [...disabled],
          },
        },
      },
    );
  }
  return const HermesResponse.json({'restartRequired': true});
}

/// `DELETE /plugins/{name}`.
Future<HermesResponse> removePlugin(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  ctx.cache.remove(_catalogKey);
  await ctx.rest.send(
    'DELETE',
    '/api/dashboard/agent-plugins/${Uri.encodeComponent(name)}',
    bot: defaultBotId,
    timeout: const Duration(seconds: 60),
  );
  return const HermesResponse.json({'restartRequired': true});
}

/// `GET /plugins/catalog`: Hermes's curated catalog (thousands of entries),
/// searched and cut to a page here.
Future<HermesResponse> getPluginCatalog(
  HermesContext ctx,
  HermesRequest req,
) async {
  final needle = (req.queryParam('q') ?? '').trim().toLowerCase();
  final category = req.queryParam('category') ?? '';
  final limit = (int.tryParse(req.queryParam('limit') ?? '') ?? 50).clamp(
    1,
    100,
  );
  final res = obj(
    await ctx.cache.get(
      _catalogKey,
      const Duration(minutes: 2),
      () => ctx.rest.get(
        '/api/dashboard/plugins/catalog',
        bot: defaultBotId,
        timeout: const Duration(seconds: 60),
      ),
      now: ctx.now,
    ),
  );
  bool matches(Obj e) => [
    e['name'],
    e['title'],
    e['description'],
  ].any((x) => (str(x) ?? '').toLowerCase().contains(needle));
  final all = [
    for (final e in arr(res['entries']).map(obj))
      if (str(e['name']) != null &&
          (category.isEmpty || str(e['category']) == category) &&
          (needle.isEmpty || matches(e)))
        e,
  ];
  int tier(Obj e) => switch (str(e['tier'])) {
    'official' => 0,
    'verified' => 1,
    _ => 2,
  };
  int installed(Obj e) => isTrue(e['installed']) ? 0 : 1;
  all.sort((a, b) {
    var c = installed(a) - installed(b);
    if (c == 0) c = tier(a) - tier(b);
    if (c == 0) c = (str(a['name']) ?? '').compareTo(str(b['name']) ?? '');
    return c;
  });
  return HermesResponse.json({
    'total': all.length,
    'entries': [
      for (final e in all.take(limit))
        {
          'name': str(e['name']) ?? '',
          'title': text(e['title']) ?? str(e['name']) ?? '',
          'description': str(e['description']) ?? '',
          'tier': str(e['tier']) ?? 'community',
          'category': str(e['category']) ?? 'general',
          'version': text(e['version']),
          'docsUrl': text(e['docs_url']),
          'requiresEnv': strings(obj(e['capabilities'])['requires_env']),
          'installed': isTrue(e['installed']),
          'updateAvailable': isTrue(e['update_available']),
        },
    ],
  });
}

const _catalogKey = 'plugins.catalog';

final _catalogName = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');
final _pluginSource = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:@/#+~-]{0,299}$');
const _longCall = Duration(minutes: 10);

/// `POST /plugins/install`: from the catalog (or a git source), the way
/// Hermes's Plugins page does it: a fresh install is switched on. Hermes
/// does the whole install in this call (a clone and its Python packages),
/// so it can take minutes. A refusal is `ok: false` with Hermes's reason.
Future<HermesResponse> installPlugin(
  HermesContext ctx,
  HermesRequest req,
) async {
  final body = req.jsonBody;
  final catalogName = field(body, 'catalogName');
  final identifier = field(body, 'identifier');
  if (catalogName.isEmpty == identifier.isEmpty) {
    throw invalid('give a catalog name or a source, not both');
  }
  if (catalogName.isNotEmpty && !_catalogName.hasMatch(catalogName)) {
    throw invalid('not a catalog name');
  }
  if (identifier.isNotEmpty && !_pluginSource.hasMatch(identifier)) {
    throw invalid('not a plugin source');
  }
  ctx.cache.remove(_catalogKey);
  final Obj res;
  try {
    res = obj(
      await ctx.rest.post(
        '/api/dashboard/agent-plugins/install',
        bot: defaultBotId,
        body: {
          'identifier': identifier,
          'catalog_name': catalogName.isEmpty ? null : catalogName,
          'enable': true,
          'force': false,
        },
        timeout: _longCall,
      ),
    );
  } on HermesHttpError catch (e) {
    if (e.status != 400) rethrow;
    return HermesResponse.json({
      'ok': false,
      'name': null,
      'enabled': false,
      'restartRequired': false,
      'missingEnv': <String>[],
      'warnings': <String>[],
      'error': redact(e.detail) ?? 'Hermes refused the install',
    });
  }
  return HermesResponse.json({
    'ok': isTrue(res['ok']),
    'name': str(res['plugin_name']),
    'enabled': isTrue(res['enabled']),
    'restartRequired': isTrue(res['restart_required']),
    'missingEnv': strings(res['missing_env']),
    'warnings': [
      for (final w in arr(res['warnings']))
        if (redact(w is String ? w : jsonEncode(w)) case final s?
            when s.isNotEmpty)
          s,
    ].take(10).toList(),
    'error': redact(str(res['error'])),
  });
}

/// `POST /plugins/{name}/update`. A widened plugin or a cautious scan is
/// `needs_review` (nothing changed).
Future<HermesResponse> updatePlugin(
  HermesContext ctx,
  HermesRequest req,
) async {
  final name = req.param('name');
  checkName(name);
  ctx.cache.remove(_catalogKey);
  final Obj res;
  try {
    res = obj(
      await ctx.rest.post(
        '/api/dashboard/agent-plugins/${Uri.encodeComponent(name)}/update',
        bot: defaultBotId,
        body: const <String, Object?>{},
        timeout: _longCall,
      ),
    );
  } on HermesHttpError catch (e) {
    if (e.status != 400) rethrow;
    return HermesResponse.json({
      'status': 'failed',
      'restartRequired': false,
      'error': redact(e.detail),
    });
  }
  if (isTrue(res['consent_required']) ||
      isTrue(res['scan_blocked']) ||
      isTrue(res['held'])) {
    return HermesResponse.json({
      'status': 'needs_review',
      'restartRequired': false,
      'error': redact(str(res['error'])),
    });
  }
  final current = isTrue(res['unchanged']);
  return HermesResponse.json({
    'status': current ? 'current' : 'updated',
    'restartRequired':
        !current &&
        (!res.containsKey('restart_required') ||
            isTrue(res['restart_required'])),
    'error': null,
  });
}

/// `POST /plugins/update-all`.
Future<HermesResponse> updateAllPlugins(
  HermesContext ctx,
  HermesRequest req,
) async {
  ctx.cache.remove(_catalogKey);
  final res = obj(
    await ctx.rest.post(
      '/api/dashboard/agent-plugins/update-all',
      bot: defaultBotId,
      timeout: _longCall,
    ),
  );
  const known = {'updated', 'current', 'needs_review'};
  final results = [
    for (final r in arr(res['results']).map(obj))
      {
        'name': str(r['name']) ?? '',
        'status': known.contains(str(r['status']))
            ? str(r['status'])
            : 'failed',
        'detail': redact(str(r['detail'])),
      },
  ];
  return HermesResponse.json({
    'results': results,
    'restartRequired': results.any((r) => r['status'] == 'updated'),
  });
}
