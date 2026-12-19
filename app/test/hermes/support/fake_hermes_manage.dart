import 'dart:convert';

import 'package:yaml/yaml.dart';

import 'fake_hermes.dart';

/// What [FakeHermes] adds for the bot, model and machine screens, in the
/// shapes Hermes 1.0.3 answers: profiles made, cloned and deleted, each
/// profile's config, `.env`, local model servers, persona and memory, the
/// file API (locked to `/opt/data`), plugins, scheduled tasks, logs, the
/// health check, provider sign-in and `ui_meta` writes with revisions.
class FakeManage {
  FakeManage(this.h) {
    h.routes.add(_route);
    h.methods['profiles.configure'] = _configure;
    h.methods['profiles.set_asset'] = _setAsset;
    configs['default'] = {
      'model': {'default': 'fake-model', 'provider': 'custom'},
      'gateway': {'multiplex_profiles': true},
      'approvals': {'mode': 'manual'},
      'plugins': {
        'enabled': ['hermes-mobile-app-connector', 'botbotbot'],
      },
    };
    _row('default')
      ..['model'] = 'fake-model'
      ..['provider'] = 'custom';
    for (final f in const [
      'botbotbot/plugin.yaml',
      'botbotbot/__init__.py',
      'botbotbot/tests/test_x.py',
      'hermes-mobile-app-connector/plugin.yaml',
      'hermes-mobile-app-connector/connector/__init__.py',
    ]) {
      files['/opt/data/plugins/$f'] = utf8.encode('# $f\n');
    }
    for (final p in h.profiles) {
      if (p['is_default'] != true) _adopt('${p['name']}');
    }
  }

  final FakeHermes h;

  /// Each profile's config.yaml, as `GET /api/config` answers it.
  final configs = <String, Map<String, Object?>>{};

  /// The text `PUT /api/config/raw` saved, until a structured save.
  final raw = <String, String>{};
  final env = <String, Map<String, String>>{};
  final endpoints = <String, List<Map<String, Object?>>>{};
  final souls = <String, String>{};
  final memories = <String, List<Map<String, Object?>>>{};

  /// Absolute path → bytes.
  final files = <String, List<int>>{};
  final activated = <({String name, String home})>[];
  List<Map<String, Object?>> configIssues = [];
  int restarts = 0;
  bool doctorRunning = false;
  bool signInApproved = false;
  final logLines = [
    'INFO started\n',
    'WARN OPENAI_API_KEY=sk-abcdefgh12345678 in env\n',
    'INFO Bearer abcdefghijklmnop\n',
  ];

  /// A profile [FakeHermes.addProfile] made, given what Hermes keeps.
  void _adopt(String name) {
    configs[name] ??= {};
    final row = _row(name);
    row['model'] ??= '';
    row['provider'] ??= '';
  }

  Map<String, Object?> _row(String name) =>
      h.profiles.firstWhere((p) => p['name'] == name);

  bool _has(String name) => h.profiles.any((p) => p['name'] == name);

  String _home(String name) =>
      name == 'default' ? '/opt/data' : '/opt/data/profiles/$name';

  // --- socket ---------------------------------------------------------------

  Object? _configure(Map<String, Object?> p) {
    final name = p['name'];
    if (name is! String || !_has(name)) {
      throw const FakeRpcError(4064, 'profile not found');
    }
    final row = _row(name);
    final meta = {...(row['ui_meta'] as Map?)?.cast<String, Object?>() ?? {}};
    final revs = {
      ...(row['ui_meta_revisions'] as Map?)?.cast<String, Object?>() ?? {},
    };
    final expected =
        (p['ui_meta_expected_revisions'] as Map?)?.cast<String, Object?>() ??
        const {};
    final conflicts = <String, Object?>{};
    final incoming = (p['ui_meta'] as Map).cast<String, Object?>();
    for (final key in incoming.keys) {
      final want = expected[key];
      if (want != null && want != (revs[key] ?? 0)) conflicts[key] = revs[key];
    }
    if (conflicts.isNotEmpty) {
      return {
        'applied': {'ui_meta_conflicts': conflicts},
      };
    }
    for (final e in incoming.entries) {
      meta[e.key] = jsonDecode(jsonEncode(e.value));
      revs[e.key] = ((revs[e.key] as int?) ?? 0) + 1;
    }
    row['ui_meta'] = meta;
    row['ui_meta_revisions'] = revs;
    return {
      'applied': {'ui_meta': true},
    };
  }

  Object? _setAsset(Map<String, Object?> p) {
    final name = p['name'];
    if (name is! String || !_has(name)) {
      throw const FakeRpcError(4064, 'profile not found');
    }
    if (p['clear'] == true) {
      h.avatars.remove(name);
      _row(name)['has_avatar'] = false;
    } else {
      h.avatars[name] = p['data']! as String;
      _row(name)['has_avatar'] = true;
    }
    return {'ok': true};
  }

  // --- HTTP -----------------------------------------------------------------

  FakeReply? _route(FakeCall c) {
    final q = c.uri.queryParameters;
    final body = (c.json is Map ? c.json! as Map : const <String, Object?>{})
        .cast<String, Object?>();
    final profile = q['profile'] ?? '${body['profile'] ?? 'default'}';
    final seg = c.path.split('/');
    FakeReply ok([Object? b]) => FakeReply.json(b ?? {'ok': true});
    FakeReply missing() => FakeReply.json({'detail': 'Not found'}, status: 404);
    if (c.path.startsWith('/api/') &&
        !c.path.startsWith('/api/profiles') &&
        !c.path.startsWith('/api/files') &&
        q['profile'] != null &&
        q['profile'] != 'all' &&
        !_has(profile)) {
      return FakeReply.json({'detail': 'Profile not found'}, status: 404);
    }
    switch ((c.method, c.path)) {
      case ('GET', '/api/health'):
        return ok({'ok': true, 'version': h.version, 'auth_required': true});
      case ('GET', '/api/auth/me'):
        return ok({
          'user_id': h.username,
          'display_name': 'Admin',
          'provider': 'basic',
        });
      case ('POST', '/api/profiles'):
        return _create(body);
      case ('GET', '/api/config'):
        return ok(configs[profile]);
      case ('PUT', '/api/config'):
        if ((body['unset'] as List?)?.isNotEmpty ?? false) {
          return FakeReply.json({'detail': 'unset'}, status: 422);
        }
        configs[profile] = _merge(
          configs[profile]!,
          (body['config']! as Map).cast<String, Object?>(),
        );
        raw.remove(profile);
        return ok();
      case ('GET', '/api/config/raw'):
        return ok({
          'yaml': raw[profile] ?? jsonEncode(configs[profile]),
          'path': '${_home(profile)}/config.yaml',
        });
      case ('PUT', '/api/config/raw'):
        final text = '${body['yaml_text']}';
        final Object? doc;
        try {
          doc = loadYaml(text);
        } on YamlException catch (e) {
          return FakeReply.json({'detail': 'Invalid YAML: $e'}, status: 400);
        }
        if (doc is! Map) {
          return FakeReply.json({
            'detail': 'YAML must be a mapping',
          }, status: 400);
        }
        configs[profile] = (jsonDecode(jsonEncode(doc)) as Map)
            .cast<String, Object?>();
        raw[profile] = text;
        return ok();
      case ('GET', '/api/config/issues'):
        return ok({'issues': configIssues});
      case ('GET', '/api/env'):
        return ok(_env(profile));
      case ('PUT', '/api/env'):
        (env[profile] ??= {})['${body['key']}'] = '${body['value']}';
        return ok();
      case ('DELETE', '/api/env'):
        return env[profile]?.remove('${body['key']}') == null
            ? missing()
            : ok();
      case ('POST', '/api/env/reveal'):
        final v = env[profile]?['${body['key']}'];
        return v == null ? missing() : ok({'key': body['key'], 'value': v});
      case ('GET', '/api/model/options'):
        return ok(_options(profile));
      case ('GET', '/api/providers/oauth'):
        return ok({
          'providers': [
            {
              'id': 'nous',
              'status': {'logged_in': signInApproved},
            },
          ],
        });
      case ('POST', '/api/providers/oauth/nous/start'):
        return ok({
          'session_id': 'sess-1234',
          'user_code': 'ABCD-1234',
          'verification_url': 'https://portal.example/device',
          'expires_in': 600,
          'poll_interval': 1,
        });
      case ('GET', '/api/providers/oauth/nous/poll/sess-1234'):
        return ok({'status': signInApproved ? 'approved' : 'pending'});
      case ('GET', '/api/providers/custom-endpoints'):
        return ok({'endpoints': endpoints[profile] ?? const []});
      case ('POST', '/api/providers/custom-endpoints'):
        return _saveEndpoint(profile, body);
      case ('POST', '/api/providers/custom-endpoints/validate'):
        final url = '${body['base_url']}';
        if (url.contains('localhost') || url.contains('down.example')) {
          return ok({
            'ok': false,
            'reachable': false,
            'message': 'Connection refused',
          });
        }
        return ok({
          'ok': true,
          'reachable': true,
          'message': '',
          'models': ['m1', 'm2'],
          'resolved_base_url': url.endsWith('/v1') ? url : '$url/v1',
        });
      case ('GET', '/api/files'):
        return _list('${q['path']}');
      case ('GET', '/api/files/read'):
        final bytes = files[q['path']];
        if (bytes == null) return missing();
        return ok({
          'name': q['path']!.split('/').last,
          'data_url':
              'data:application/octet-stream;base64,'
              '${base64.encode(bytes)}',
        });
      case ('POST', '/api/files/upload'):
        final path = '${body['path']}';
        if (!path.startsWith('/opt/data/') ||
            path.split('/').last == 'config.yaml') {
          return FakeReply.json({'detail': 'refused'}, status: 403);
        }
        final data = '${body['data_url']}';
        files[path] = base64.decode(data.substring(data.indexOf(',') + 1));
        return ok({'path': path});
      case ('DELETE', '/api/files'):
        final path = '${body['path']}';
        final had = files.remove(path) != null;
        if (body['recursive'] == true) {
          files.removeWhere((k, _) => k.startsWith('$path/'));
        }
        return had || body['recursive'] == true ? ok() : missing();
      case ('POST', '/api/dashboard/agent-plugins/activate'):
        activated.add((name: '${body['name']}', home: '${body['home']}'));
        return ok({'ok': true, 'loaded': true});
      case ('GET', '/api/profiles/sessions'):
        return ok({'sessions': const <Object?>[], 'total': 3});
      case ('GET', '/api/learning/graph'):
        return ok({'memory': memories[profile] ?? const []});
      case ('PUT', '/api/learning/node'):
      case ('DELETE', '/api/learning/node'):
        final m = RegExp(r'^memory:(\w+):(\d+)').firstMatch('${body['id']}');
        final list = memories[profile] ?? [];
        final i = int.parse(m?[2] ?? '-1');
        if (i < 0 || i >= list.length) return missing();
        if (c.method == 'DELETE') {
          list.removeAt(i);
        } else {
          list[i] = {...list[i], 'body': body['content']};
        }
        return ok();
      case ('GET', '/api/skills'):
        return ok([
          {'name': 's1', 'enabled': true},
          {'name': 's2', 'enabled': false},
        ]);
      case ('GET', '/api/mcp/servers'):
        return ok({'servers': const <Object?>[]});
      case ('POST', '/api/gateway/restart'):
        restarts++;
        return ok({'ok': true, 'pid': 42, 'name': 'gateway-restart'});
      case ('POST', '/api/ops/doctor'):
        doctorRunning = true;
        return ok({'ok': true, 'pid': 43, 'name': 'doctor'});
      case ('GET', '/api/actions/doctor/status'):
        return ok({
          'name': 'doctor',
          'running': doctorRunning,
          'exit_code': doctorRunning ? null : 1,
          'lines': [
            'Checking...',
            'Found 2 issue(s) to address:',
            '  1. The gateway is not',
            '     running',
            '  2. No model is set',
            'Tip: run hermes setup',
          ],
        });
      case ('GET', '/api/logs'):
        final search = q['search'] ?? '';
        return ok({
          'file': q['file'],
          'lines': [
            for (final l in logLines)
              if (l.contains(search)) l,
          ],
        });
    }
    // /api/profiles/{name}[/soul|description|model]
    if (seg.length >= 4 && seg[1] == 'api' && seg[2] == 'profiles') {
      final name = seg[3];
      if (!_has(name)) return missing();
      final row = _row(name);
      switch ((c.method, seg.length == 5 ? seg[4] : '')) {
        case ('DELETE', ''):
          h.profiles.remove(row);
          files.removeWhere((k, _) => k.startsWith('${_home(name)}/'));
          configs.remove(name);
          return ok();
        case ('GET', 'soul'):
          return ok({'content': souls[name] ?? '', 'exists': true});
        case ('PUT', 'soul'):
          souls[name] = '${body['content']}';
          return ok();
        case ('PUT', 'description'):
          row['description'] = body['description'];
          return ok();
        case ('PUT', 'model'):
          row['model'] = body['model'];
          row['provider'] = body['provider'];
          return ok();
      }
    }
    // /api/cron/jobs/{id}/pause|resume
    if (seg.length == 6 && seg[2] == 'cron' && c.method == 'POST') {
      final job = h.cronJobs
          .whereType<Map<Object?, Object?>>()
          .where((j) => j['id'] == seg[4])
          .firstOrNull;
      if (job == null) return missing();
      job['state'] = seg[5] == 'pause' ? 'paused' : 'scheduled';
      job['enabled'] = seg[5] != 'pause';
      return ok({'job': job});
    }
    // /api/providers/custom-endpoints/{id}
    if (seg.length == 5 &&
        seg[3] == 'custom-endpoints' &&
        c.method == 'DELETE') {
      final list = endpoints[profile] ?? [];
      final before = list.length;
      list.removeWhere((e) => e['id'] == seg[4]);
      return list.length == before ? missing() : ok();
    }
    return null;
  }

  FakeReply _create(Map<String, Object?> b) {
    final name = '${b['name']}';
    if (_has(name)) {
      return FakeReply.json({'detail': 'exists'}, status: 409);
    }
    final from = b['clone_from'] as String?;
    h.profiles.add({
      'name': name,
      'path': _home(name),
      'is_default': false,
      'display_name': null,
      'description': b['description'] ?? '',
      'model': b['model'] ?? (from == null ? '' : _row(from)['model']),
      'provider': b['provider'] ?? (from == null ? '' : _row(from)['provider']),
      'ui_meta': <String, Object?>{},
      'has_avatar': false,
    });
    if (from != null) {
      // A clone copies config.yaml, .env, SOUL.md, skills, memory and
      // plugins; not profile.yaml (ui_meta) or the avatar.
      configs[name] =
          jsonDecode(jsonEncode(configs[from])) as Map<String, Object?>;
      env[name] = {...?env[from]};
      endpoints[name] = [
        for (final e in endpoints[from] ?? const <Map<String, Object?>>[])
          {...e},
      ];
      souls[name] = souls[from] ?? '';
      final prefix = '${_home(from)}/plugins/';
      for (final e in [...files.entries]) {
        if (e.key.startsWith(prefix)) {
          files['${_home(name)}/plugins/${e.key.substring(prefix.length)}'] =
              e.value;
        }
      }
    } else {
      configs[name] = {};
      if (b['soul'] != null) souls[name] = '${b['soul']}';
    }
    return FakeReply.json({'ok': true, 'name': name, 'path': _home(name)});
  }

  FakeReply _saveEndpoint(String profile, Map<String, Object?> b) {
    final list = endpoints[profile] ??= [];
    final id = '${b['id']}';
    final old = list.where((e) => e['id'] == id).firstOrNull;
    final keyEnv = '${id.toUpperCase().replaceAll('-', '_')}_API_KEY';
    final key = b['api_key'];
    if (key is String && key.isNotEmpty) (env[profile] ??= {})[keyEnv] = key;
    if (key == '') env[profile]?.remove(keyEnv);
    final hasKey = env[profile]?[keyEnv] != null;
    final entry = {
      'id': id,
      'name': b['name'],
      'base_url': b['base_url'],
      'model': b['model'],
      'models': b['models'] ?? const [],
      'api_mode': b['api_mode'] ?? '',
      'has_api_key': hasKey,
      'api_key_preview': hasKey ? '\${$keyEnv}' : '',
      'is_current': false,
      'source': 'providers',
    };
    if (old != null) {
      list[list.indexOf(old)] = entry;
    } else {
      list.add(entry);
    }
    return FakeReply.json({'ok': true, 'endpoint': entry});
  }

  FakeReply _list(String dir) {
    final prefix = '$dir/';
    final names = <String, bool>{};
    for (final path in files.keys) {
      if (!path.startsWith(prefix)) continue;
      final rest = path.substring(prefix.length).split('/');
      names[rest.first] = rest.length > 1 || (names[rest.first] ?? false);
    }
    if (names.isEmpty) {
      return FakeReply.json({'detail': 'Not found'}, status: 404);
    }
    return FakeReply.json({
      'path': dir,
      'entries': [
        for (final e in names.entries)
          {
            'name': e.key,
            'path': '$prefix${e.key}',
            'is_directory': e.value,
            'size': e.value ? 0 : files['$prefix${e.key}']!.length,
            'mtime': h.now().millisecondsSinceEpoch / 1000,
            'mime_type': 'application/octet-stream',
          },
      ],
    });
  }

  Map<String, Object?> _env(String profile) {
    final set = env[profile] ?? const <String, String>{};
    Map<String, Object?> row(
      String name, {
      String? provider,
      bool password = true,
      bool advanced = false,
    }) => {
      'is_set': set[name] != null,
      'redacted_value': set[name] == null
          ? null
          : '${set[name]!.substring(0, 2)}…',
      'description': '$name description',
      'url': provider == null ? null : 'https://$provider.example/keys',
      'category': 'provider',
      'is_password': password,
      'provider': provider,
      'advanced': advanced,
    };
    return {
      'OPENROUTER_API_KEY': row('OPENROUTER_API_KEY', provider: 'openrouter'),
      'ANTHROPIC_API_KEY': row('ANTHROPIC_API_KEY', provider: 'anthropic'),
      'API_SERVER_KEY': row('API_SERVER_KEY'),
      'HERMES_DASHBOARD_TOKEN': row('HERMES_DASHBOARD_TOKEN'),
      'LOG_LEVEL': row('LOG_LEVEL', password: false),
      for (final name in set.keys)
        if (!const {'OPENROUTER_API_KEY', 'ANTHROPIC_API_KEY'}.contains(name))
          name: row(name, advanced: true),
    };
  }

  Map<String, Object?> _options(String profile) {
    final row = _row(profile);
    return {
      'model': row['model'],
      'provider': row['provider'],
      'providers': [
        for (final e in endpoints[profile] ?? const <Map<String, Object?>>[])
          {
            'slug': e['id'],
            'name': e['name'],
            'is_current': row['provider'] == e['id'],
            'is_user_defined': true,
            'authenticated': true,
            'source': 'providers',
            'models': e['models'],
          },
        {
          'slug': 'openrouter',
          'name': 'OpenRouter',
          'is_user_defined': false,
          'authenticated': env[profile]?['OPENROUTER_API_KEY'] != null,
          'source': 'env',
          'models': ['openrouter/auto'],
        },
        {
          'slug': 'deepseek',
          'name': 'DeepSeek',
          'is_user_defined': false,
          'authenticated': true,
          'source': 'env',
          'models': ['deepseek-chat'],
        },
        {
          'slug': 'mistral',
          'name': 'Mistral',
          'is_user_defined': false,
          'authenticated': true,
          'source': 'canonical',
          'models': const <String>[],
        },
      ],
    };
  }
}

Map<String, Object?> _merge(Map<String, Object?> a, Map<String, Object?> b) {
  final out = {...a};
  for (final e in b.entries) {
    final old = out[e.key];
    out[e.key] = old is Map && e.value is Map
        ? _merge(old.cast<String, Object?>(), (e.value! as Map).cast())
        : e.value;
  }
  return out;
}
