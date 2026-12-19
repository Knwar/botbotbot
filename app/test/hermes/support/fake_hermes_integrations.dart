import 'fake_hermes.dart';

/// Hermes 1.0.3's dashboard routes for skills, plugins, MCP servers, tools,
/// memory providers, messaging, pairing, files, sessions, webhooks and
/// analytics, per profile (`?profile=`), in the shapes Hermes answers with.
/// Install on a [FakeHermes] with [FakeIntegrations.install].
class FakeIntegrations {
  FakeIntegrations(this.hermes);

  final FakeHermes hermes;

  /// Profile → its skills (`/api/skills` rows).
  final skills = <String, List<Map<String, Object?>>>{};

  /// Profile → its config (`/api/config`), deep-merged on PUT like Hermes.
  final config = <String, Map<String, Object?>>{};

  /// `/api/dashboard/plugins/hub` rows (installed plugins).
  final plugins = <Map<String, Object?>>[];

  /// `/api/dashboard/plugins/catalog` entries.
  final pluginCatalog = <Map<String, Object?>>[];

  /// Install bodies Hermes was sent.
  final pluginInstalls = <Map<String, Object?>>[];

  /// Catalog names Hermes refuses with 400 and this detail.
  final refusedInstalls = <String, String>{};

  /// `/api/skills/hub/sources` featured, and the search results.
  final hubFeatured = <Map<String, Object?>>[];
  final hubResults = <Map<String, Object?>>[];
  final hubInstalls = <Map<String, Object?>>[];

  /// Profile → its MCP servers (`/api/mcp/servers` rows).
  final mcp = <String, List<Map<String, Object?>>>{};

  /// OAuth flows by ID.
  final flows = <String, Map<String, Object?>>{};

  /// Profile → toolset rows (`/api/tools/toolsets`).
  final toolsets = <String, List<Map<String, Object?>>>{};

  /// Profile → `/api/memory`.
  final memory = <String, Map<String, Object?>>{};
  final memorySetups = <String>[];

  /// Profile → `/api/messaging/platforms`.
  final messaging = <String, Map<String, Object?>>{};

  /// PUT bodies for messaging platforms, as `profile/platform`.
  final messagingSaves = <String, Map<String, Object?>>{};

  /// Telegram/WhatsApp onboarding, by pairing ID (any profile, as Hermes).
  final onboarding = <String, Map<String, Object?>>{};

  /// Profile → `{pending: [...], approved: [...]}` (`/api/pairing`).
  final pairing = <String, Map<String, List<Map<String, Object?>>>>{};

  /// Folder → `/api/files` entries.
  final files = <String, List<Map<String, Object?>>>{};
  final deletedFiles = <String>[];

  /// Profile → `/api/sessions` rows; session ID → its messages.
  final sessions = <String, List<Map<String, Object?>>>{};
  final messages = <String, List<Map<String, Object?>>>{};

  /// `/api/webhooks` (main profile).
  Map<String, Object?> webhooks = {
    'enabled': false,
    'base_url': 'http://localhost:8644',
    'subscriptions': <Map<String, Object?>>[],
  };

  /// Profile → `/api/analytics/usage` and `/api/analytics/models`.
  final usage = <String, Map<String, Object?>>{};
  final models = <String, Map<String, Object?>>{};

  int _serial = 0;

  /// Adds the routes, and `profiles.configure` (ui_meta merged key by key,
  /// null deletes) on the socket.
  FakeIntegrations install() {
    hermes.routes.add(handle);
    hermes.methods['profiles.configure'] = (p) {
      final name = p['name'];
      final profile = hermes.profiles
          .where(
            (x) =>
                x['name'] == name ||
                (name == 'default' && x['is_default'] == true),
          )
          .firstOrNull;
      if (profile == null) throw const FakeRpcError(4064, 'profile not found');
      final meta = {...?(profile['ui_meta'] as Map?)?.cast<String, Object?>()};
      for (final e in ((p['ui_meta'] as Map?) ?? const {}).entries) {
        if (e.value == null) {
          meta.remove(e.key);
        } else {
          meta['${e.key}'] = e.value;
        }
      }
      profile['ui_meta'] = meta;
      return {
        'applied': {'ui_meta': true},
      };
    };
    return this;
  }

  static FakeReply _json(Object? body, {int status = 200}) =>
      FakeReply.json(body, status: status);

  static FakeReply _detail(int status, String detail) =>
      FakeReply.json({'detail': detail}, status: status);

  FakeReply? handle(FakeCall c) {
    final profile = c.uri.queryParameters['profile'] ?? 'default';
    final body = (c.json is Map ? c.json! as Map : const <String, Object?>{})
        .cast<String, Object?>();
    final seg = c.path.split('/').skip(2).toList(); // after /api
    switch ((c.method, seg)) {
      // --- skills
      case ('GET', ['skills']):
        return _json(skills[profile] ?? const []);
      case ('PUT', ['skills', 'toggle']):
        final s = (skills[profile] ?? const []).where(
          (s) => s['name'] == body['name'],
        );
        if (s.isEmpty) return _detail(404, 'skill not found');
        s.first['enabled'] = body['enabled'];
        return _json({'ok': true});
      case ('GET', ['skills', 'hub', 'sources']):
        return _json({'sources': const <Object?>[], 'featured': hubFeatured});
      case ('GET', ['skills', 'hub', 'search']):
        final q = c.uri.queryParameters['q'] ?? '';
        return _json({
          'results': [
            for (final r in hubResults)
              if ('${r['name']}'.contains(q)) r,
          ],
        });
      case ('POST', ['skills', 'hub', 'install']):
        hubInstalls.add({...body, 'profile': profile});
        return _json({'ok': true, 'started': true});

      // --- config
      case ('GET', ['config']):
        return _json(config[profile] ?? const {});
      case ('PUT', ['config']):
        final into = config.putIfAbsent(profile, () => {});
        _merge(into, (body['config'] as Map).cast<String, Object?>());
        return _json({'ok': true});

      // --- plugins
      case ('GET', ['dashboard', 'plugins', 'hub']):
        return _json({'plugins': plugins});
      case ('GET', ['dashboard', 'plugins', 'catalog']):
        return _json({'entries': pluginCatalog});
      case ('POST', ['dashboard', 'agent-plugins', 'install']):
        pluginInstalls.add(body);
        final name = '${body['catalog_name'] ?? body['identifier']}';
        if (refusedInstalls[name] case final why?) return _detail(400, why);
        for (final e in pluginCatalog) {
          if (e['name'] == name) e['installed'] = true;
        }
        return _json({
          'ok': true,
          'plugin_name': name,
          'enabled': true,
          'restart_required': true,
          'missing_env': ['EXAMPLE_API_KEY'],
          'warnings': ['uses key sk-abcdef1234567890 from env'],
        });
      case ('POST', ['dashboard', 'agent-plugins', 'update-all']):
        return _json({
          'results': [
            {'name': 'alpha', 'status': 'updated'},
            {'name': 'beta', 'status': 'current'},
            {'name': 'gamma', 'status': 'exploded', 'detail': 'no network'},
          ],
        });
      case ('POST', ['dashboard', 'agent-plugins', final name, 'update']):
        return _json(
          name == 'held'
              ? {'ok': false, 'consent_required': true}
              : {'ok': true, 'unchanged': name == 'current'},
        );
      case ('DELETE', ['dashboard', 'agent-plugins', final name]):
        plugins.removeWhere((p) => p['name'] == name);
        return _json({'ok': true});

      // --- MCP
      case ('GET', ['mcp', 'servers']):
        return _json({'servers': mcp[profile] ?? const []});
      case ('POST', ['mcp', 'servers']):
        final list = mcp.putIfAbsent(profile, () => []);
        if (list.any((s) => s['name'] == body['name'])) {
          return _detail(409, 'exists');
        }
        list.add({
          'name': body['name'],
          'transport': body['url'] != null ? 'http' : 'stdio',
          'url': body['url'],
          'command': body['command'],
          'auth': body['auth'] ?? 'none',
          'enabled': true,
          'source': 'config',
          'tools': null,
        });
        return _json({'ok': true});
      case ('PUT', ['mcp', 'servers', final name, 'enabled']):
        final s = _server(profile, name);
        if (s == null) return _detail(404, 'not found');
        s['enabled'] = body['enabled'];
        return _json({'ok': true});
      case ('PUT', ['mcp', 'servers', final name, 'tools']):
        final s = _server(profile, name);
        if (s == null) return _detail(404, 'not found');
        s['tools'] = {'include': body['include'], 'exclude': body['exclude']};
        return _json({'ok': true});
      case ('DELETE', ['mcp', 'servers', final name]):
        final s = _server(profile, name);
        if (s == null) return _detail(404, 'not found');
        mcp[profile]!.remove(s);
        return _json({'ok': true});
      case ('POST', ['mcp', 'servers', final name, 'test']):
        if (_server(profile, name) == null) return _detail(404, 'not found');
        return _json({
          'ok': true,
          'tools': [
            {'name': 'echo'},
            'shout',
          ],
        });
      case ('POST', ['mcp', 'servers', final name, 'auth']):
        if (_server(profile, name) == null) return _detail(404, 'not found');
        final id = 'flow-${++_serial}-0123456789';
        final redirect = _server(profile, name)!['redirect'] =
            'http://${c.headers['host']}/api/mcp/oauth/callback/$name';
        flows[id] = {
          'flow_id': id,
          'server_name': name,
          'status': 'authorization_required',
          'authorization_url':
              'https://auth.example/authorize?redirect_uri=$redirect',
        };
        return _json(flows[id]);
      case ('GET', ['mcp', 'oauth', 'flows', final id]):
        return flows[id] == null ? _detail(404, 'no flow') : _json(flows[id]);
      case ('DELETE', ['mcp', 'oauth', 'flows', final id]):
        flows.remove(id);
        return _json({'ok': true});

      // --- tools
      case ('GET', ['tools', 'toolsets']):
        final off =
            ((config[profile]?['agent'] as Map?)?['disabled_toolsets']
                as List?) ??
            const [];
        return _json([
          for (final t in toolsets[profile] ?? const <Map<String, Object?>>[])
            {...t, 'enabled': t['enabled'] == true && !off.contains(t['name'])},
        ]);
      case ('PUT', ['tools', 'toolsets', final name]):
        for (final t in toolsets[profile] ?? const <Map<String, Object?>>[]) {
          if (t['name'] == name) t['enabled'] = body['enabled'];
        }
        return _json({'ok': true, 'post_setup_started': null});
      case ('POST', ['tools', 'toolsets', _, 'post-setup']):
        return _json({'ok': true, 'started': true});
      case ('GET', ['actions', 'tools-post-setup', 'status']):
        return _json({
          'running': false,
          'exit_code': 0,
          'lines': ['done'],
        });

      // --- memory providers
      case ('GET', ['memory']):
        return _json(
          memory[profile] ?? {'active': '', 'providers': const <Object?>[]},
        );
      case ('POST', ['memory', 'providers', final name, 'setup']):
        memorySetups.add('$profile/$name');
        return _json({
          'ok': false,
          'status': {'status': 'available'},
          'results': [
            {'name': 'pip', 'kind': 'python', 'status': 'ok'},
            {
              'name': 'tool',
              'kind': 'external',
              'status': 'failed',
              'stderr': 'error: token sk-abcdef1234567890 rejected',
            },
          ],
        });

      // --- messaging
      case ('GET', ['messaging', 'platforms']):
        return _json(messaging[profile] ?? {'platforms': const <Object?>[]});
      case ('PUT', ['messaging', 'platforms', final platform]):
        messagingSaves['$profile/$platform'] = body;
        return _json({
          'ok': true,
          'live': {'applied': false, 'state': 'connected'},
        });
      case ('POST', ['messaging', 'telegram', 'onboarding', 'start']):
        final id = 'tg${++_serial}';
        onboarding[id] = {'kind': 'telegram', 'status': 'waiting'};
        return _json({
          'pairing_id': id,
          'deep_link': 'https://t.me/newbot?start=$id',
          'suggested_username': 'my_hermes_bot',
          'expires_at': '2026-12-19T10:10:00Z',
        });
      case ('POST', ['messaging', 'whatsapp', 'onboarding', 'start']):
        final id = 'wa${++_serial}';
        onboarding[id] = {'kind': 'whatsapp', 'status': 'waiting'};
        return _json({'pairing_id': id, 'status': 'starting'});
      case ('GET', ['messaging', final kind, 'onboarding', final id]):
        final o = onboarding[id];
        if (o == null || o['kind'] != kind) return _detail(410, 'expired');
        return _json(o);
      case ('POST', ['messaging', final kind, 'onboarding', final id, 'apply']):
        final o = onboarding.remove(id);
        if (o == null || o['kind'] != kind) return _detail(410, 'expired');
        messagingSaves['$profile/$kind'] = body;
        return _json({'ok': true, 'needs_restart': true, ...o});
      case ('DELETE', ['messaging', _, 'onboarding', final id]):
        onboarding.remove(id);
        return _json({'ok': true});

      // --- pairing
      case ('GET', ['pairing']):
        final p = pairing[profile];
        return p == null ? _detail(404, 'no store') : _json(p);
      case ('POST', ['pairing', 'approve']):
        final p = pairing[profile];
        final pending = p?['pending']?.where(
          (r) =>
              r['platform'] == body['platform'] &&
              r['request_id'] == body['request_id'],
        );
        if (p == null || pending!.isEmpty) return _detail(404, 'gone');
        final r = pending.first;
        p['pending']!.remove(r);
        p['approved']!.add({
          'platform': r['platform'],
          'user_id': r['user_id'],
          'user_name': r['user_name'],
          'approved_at': 1766138400,
        });
        return _json({'ok': true});
      case ('POST', ['pairing', 'revoke']):
        pairing[profile]?['approved']?.removeWhere(
          (u) =>
              u['platform'] == body['platform'] &&
              u['user_id'] == body['user_id'],
        );
        return _json({'ok': true});

      // --- files and sessions
      case ('GET', ['files']):
        final dir = c.uri.queryParameters['path'] ?? '';
        final entries = files[dir];
        return entries == null
            ? _detail(404, 'no such folder')
            : _json({'path': dir, 'entries': entries});
      case ('DELETE', ['files']):
        final path = '${body['path']}';
        deletedFiles.add(path);
        final cut = path.lastIndexOf('/');
        files[path.substring(0, cut)]?.removeWhere(
          (e) => e['name'] == path.substring(cut + 1),
        );
        return _json({'ok': true});
      case ('GET', ['sessions']):
        final source = c.uri.queryParameters['source'];
        return _json({
          'sessions': [
            for (final s in sessions[profile] ?? const <Map<String, Object?>>[])
              if (source == null || s['source'] == source) s,
          ],
        });
      case ('GET', ['sessions', final id, 'messages']):
        return _json({'messages': messages[id] ?? const []});

      // --- webhooks
      case ('GET', ['webhooks']):
        return _json(webhooks);
      case ('POST', ['webhooks', 'enable']):
        webhooks['enabled'] = true;
        return _json({'ok': true, 'needs_restart': false});
      case ('POST', ['webhooks']):
        final sub = {
          ...body,
          'enabled': true,
          'secret_set': true,
          'created_at': 1766138400,
        };
        (webhooks['subscriptions']! as List).add(sub);
        return _json({...sub, 'secret': 'whsec-${++_serial}'});
      case ('PUT', ['webhooks', final name, 'enabled']):
        for (final s
            in (webhooks['subscriptions']! as List)
                .cast<Map<String, Object?>>()) {
          if (s['name'] == name) s['enabled'] = body['enabled'];
        }
        return _json({'name': name, 'enabled': body['enabled']});
      case ('DELETE', ['webhooks', final name]):
        (webhooks['subscriptions']! as List).removeWhere(
          (s) => (s as Map)['name'] == name,
        );
        return _json({'ok': true});

      // --- analytics
      case ('GET', ['analytics', 'usage']):
        final u = usage[profile];
        return u == null ? _detail(500, 'no analytics') : _json(u);
      case ('GET', ['analytics', 'models']):
        return _json(models[profile] ?? {'models': const <Object?>[]});
    }
    return null;
  }

  Map<String, Object?>? _server(String profile, String name) =>
      (mcp[profile] ?? const []).where((s) => s['name'] == name).firstOrNull;

  static void _merge(Map<String, Object?> into, Map<String, Object?> from) {
    for (final e in from.entries) {
      final held = into[e.key];
      if (e.value is Map) {
        final copy = <String, Object?>{
          if (held is Map) ...held.cast<String, Object?>(),
        };
        _merge(copy, (e.value! as Map).cast<String, Object?>());
        into[e.key] = copy;
      } else {
        into[e.key] = e.value;
      }
    }
  }
}
