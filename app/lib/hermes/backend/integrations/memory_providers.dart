import 'dart:convert';

import '../hermes_backend.dart';
import 'hermes_json.dart';

/// A bot's memory provider (Honcho, Mem0, Supermemory, Holographic, ...):
/// Hermes's memory settings, per profile (`/api/memory*?profile=<bot>`).
/// A secret setting is write-only: it comes back as set or not. Saving a
/// provider's settings also makes it the one in use (Hermes does both in
/// one call); Hermes's built-in memory is provider `''`.

final _provider = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$');
final _fieldKey = RegExp(r'^[A-Za-z0-9_.-]{1,100}$');
const _kinds = {'text', 'secret', 'boolean', 'integer', 'number', 'select'};
const _statuses = {'ready', 'needs_config', 'unavailable', 'missing'};
const _slow = Duration(seconds: 30);

String _checkProvider(String name) {
  if (!_provider.hasMatch(name)) {
    throw const HermesProblem(
      404,
      'memory_provider_not_found',
      'no memory provider with this name',
    );
  }
  return name;
}

bool _hasSetupSteps(Obj setup) =>
    arr(setup['pip_dependencies']).isNotEmpty ||
    arr(setup['external_dependencies']).isNotEmpty ||
    isTrue(setup['python_dependencies_declared']);

/// `GET /bots/{id}/memory-providers`: the one in use, and every provider.
Future<HermesResponse> listMemoryProviders(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final res = obj(await ctx.rest.get('/api/memory', bot: bot, timeout: _slow));
  return HermesResponse.json({
    'active': str(res['active']) ?? '',
    'providers': [
      for (final p in arr(res['providers']).map(obj))
        if (str(p['name']) case final name?)
          () {
            final setup = obj(p['setup']);
            final status = str(p['status']);
            return {
              'name': name,
              'description': str(p['description']) ?? '',
              'status': _statuses.contains(status) ? status : 'unavailable',
              'configured': isTrue(p['configured']),
              'dependenciesInstalled':
                  !setup.containsKey('dependencies_installed') ||
                  isTrue(setup['dependencies_installed']),
              'hasSetupSteps': _hasSetupSteps(setup),
              'requiredEnv': [
                for (final e in arr(setup['required_env']))
                  ?(e is String ? e : str(obj(e)['name'])),
              ],
            };
          }(),
    ],
  });
}

String _scalar(Object? x) => switch (x) {
  final String s => s,
  final num n => '$n',
  final bool b => '$b',
  _ => '',
};

Map<String, Object?>? _field(Obj f) {
  final key = str(f['key']);
  if (key == null) return null;
  final raw = str(f['kind']) ?? 'text';
  final kind = _kinds.contains(raw)
      ? raw
      : (raw == 'bool' ? 'boolean' : 'text');
  return {
    'key': key,
    'label': str(f['label']) ?? key,
    'kind': kind,
    'description': str(f['description']) ?? '',
    'placeholder': str(f['placeholder']) ?? '',
    'required': isTrue(f['required']),
    'set': isTrue(f['is_set']),
    'value': kind == 'secret' ? null : _scalar(f['value']),
    'url': text(f['url']),
    'options': [
      for (final o in arr(f['options']).map(obj))
        {
          'value': _scalar(o['value']),
          'label': str(o['label']) ?? _scalar(o['value']),
        },
    ],
    // Shown only while these other settings have these values.
    'showWhen': [
      for (final MapEntry(:key, :value) in obj(f['when']).entries)
        {'key': key, 'value': value is String ? value : jsonEncode(value)},
    ],
    'minimum': numOf(f['minimum']),
    'maximum': numOf(f['maximum']),
  };
}

/// `GET /bots/{id}/memory-providers/{name}`: its settings, secrets as set or
/// not.
Future<HermesResponse> getMemoryProvider(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final name = _checkProvider(req.param('name'));
  final res = obj(
    await ctx.rest.get(
      '/api/memory/providers/$name/config',
      bot: bot,
      timeout: _slow,
    ),
  );
  return HermesResponse.json({
    'name': name,
    'label': str(res['label']) ?? name,
    'fields': [for (final f in arr(res['fields'])) ?_field(obj(f))],
  });
}

Map<String, String> _values(Object? values) {
  final out = <String, String>{};
  for (final MapEntry(:key, :value) in obj(values).entries) {
    if (!_fieldKey.hasMatch(key)) {
      throw invalid(
        'not a setting: ${key.length > 40 ? key.substring(0, 40) : key}',
      );
    }
    final v = str(value) ?? '';
    if (v.length > 8000) throw invalid('$key is too long');
    out[key] = v;
  }
  return out;
}

/// `PUT /bots/{id}/memory-providers/{name}`: saves its settings and makes it
/// the bot's memory. An empty secret keeps the saved one. Hermes refuses a
/// provider that is not ready (with its reason).
Future<HermesResponse> saveMemoryProvider(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final name = _checkProvider(req.param('name'));
  final res = obj(
    await ctx.rest.send(
      'PUT',
      '/api/memory/providers/$name/config',
      bot: bot,
      body: {'values': _values(req.jsonBody['values'])},
      timeout: _slow,
    ),
  );
  return HermesResponse.json({
    'active': str(res['active']) ?? name,
    'restartRequired': true,
  });
}

/// `POST /bots/{id}/memory-providers/{name}/setup`: installs what the
/// provider needs (its Python packages, tools). Can take minutes.
Future<HermesResponse> setupMemoryProvider(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final name = _checkProvider(req.param('name'));
  final values = req.body is Map ? req.jsonBody['values'] : null;
  final res = obj(
    await ctx.rest.post(
      '/api/memory/providers/$name/setup',
      bot: bot,
      body: {'values': _values(values)},
      timeout: const Duration(minutes: 10),
    ),
  );
  final status = str(obj(res['status'])['status']);
  return HermesResponse.json({
    'ok': isTrue(res['ok']),
    'status': _statuses.contains(status) ? status : null,
    'steps': [
      for (final r in arr(res['results']).map(obj))
        {
          'name': str(r['name']) ?? '',
          'kind': str(r['kind']) ?? '',
          'status': str(r['status']) ?? '',
          // Hermes's error output, short, only for a failed step.
          'detail': str(r['status']) == 'failed'
              ? redact(_tail(str(r['stderr']) ?? '', 400))
              : null,
        },
    ],
  });
}

String _tail(String s, int n) => s.length > n ? s.substring(s.length - n) : s;

/// `PUT /bots/{id}/memory-provider`: which provider the bot uses; `''` is
/// Hermes's built-in memory.
Future<HermesResponse> setMemoryProvider(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final provider = str(req.jsonBody['provider']) ?? '';
  if (provider.isNotEmpty) _checkProvider(provider);
  final res = obj(
    await ctx.rest.put(
      '/api/memory/provider',
      bot: bot,
      body: {'provider': provider},
    ),
  );
  return HermesResponse.json({
    'active': str(res['active']) ?? provider,
    'restartRequired': true,
  });
}
