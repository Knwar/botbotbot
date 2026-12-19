import '../../hermes_errors.dart';
import '../hermes_backend.dart';
import '../integrations/hermes_json.dart';

/// A bot's messaging platforms (Telegram, Discord, WhatsApp, ...): Hermes's
/// Channels page, per profile (`/api/messaging/*?profile=<bot>`). Each bot
/// has its own connections (its own Telegram bot token).
///
/// Secrets never reach the phone: a field says whether it is set, and only
/// allowlists (comma-separated IDs, which Hermes returns in clear) carry
/// their value. A field left out of an update keeps what it has.

/// Platforms Hermes and its plugins use themselves (the API server,
/// webhooks, the relay): not listed, not editable.
const internalPlatforms = {
  'api_server',
  'webhook',
  'msgraph_webhook',
  'relay',
  'local',
};

final _platformId = RegExp(r'^[a-z0-9][a-z0-9_]{0,63}$');
final _envKey = RegExp(r'^[A-Z][A-Z0-9_]{0,99}$');
final _catalogName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,99}$');
const _maxValue = 4000;
const _slow = Duration(seconds: 45);

String _checkPlatform(String id) {
  if (!_platformId.hasMatch(id) || internalPlatforms.contains(id)) {
    throw const HermesProblem(
      404,
      'platform_not_found',
      'no messaging platform with this ID',
    );
  }
  return id;
}

Map<String, Object?>? _field(Obj f) {
  final key = str(f['key']);
  if (key == null) return null;
  final secret = isTrue(f['is_password']);
  final list = !secret && isTrue(f['is_list']);
  return {
    'key': key,
    'label': str(f['prompt']) ?? key,
    'description': str(f['description']) ?? '',
    'help': str(f['help']) ?? '',
    'url': str(f['url']),
    'required': isTrue(f['required']),
    'secret': secret,
    'list': list,
    'advanced': isTrue(f['advanced']),
    'set': isTrue(f['is_set']),
    // Allowlists only: everything else stays on the machine.
    'value': list ? (str(f['value']) ?? '') : null,
  };
}

Map<String, Object?>? _platform(Obj p) {
  final id = str(p['id']);
  if (id == null || internalPlatforms.contains(id)) return null;
  final mode = str(obj(p['whatsapp_setup'])['mode']) ?? '';
  return {
    'id': id,
    'name': str(p['name']) ?? id,
    'description': str(p['description']) ?? '',
    'docsUrl': text(p['docs_url']),
    'enabled': isTrue(p['enabled']),
    'configured': isTrue(p['configured']),
    'state': str(p['state']) ?? 'unknown',
    'errorMessage': redact(str(p['error_message'])),
    'gatewayRunning': isTrue(p['gateway_running']),
    'fields': [for (final f in arr(p['env_vars'])) ?_field(obj(f))],
    'whatsappMode': id == 'whatsapp' && mode.isNotEmpty ? mode : null,
  };
}

Map<String, Object?>? _catalog(Obj c) {
  final name = str(c['name']);
  if (name == null) return null;
  final blocked = str(c['blocked']) ?? '';
  return {
    'name': name,
    'title': str(c['title']) ?? name,
    'summary': str(c['summary']) ?? '',
    'badge': str(c['badge']),
    'blockedReason': blocked.isEmpty
        ? null
        : (str(c['blocked_reason']) ?? blocked),
  };
}

Future<Obj> _platformsOf(HermesContext ctx, String bot) async => obj(
  await ctx.rest.get(
    '/api/messaging/platforms',
    bot: bot,
    timeout: const Duration(seconds: 30),
  ),
);

/// `GET /bots/{id}/messaging`: every platform Hermes knows for the bot, and
/// the catalog ones it could add.
Future<HermesResponse> getBotMessaging(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final res = await _platformsOf(ctx, bot);
  final raw = arr(res['platforms']).map(obj).toList();
  return HermesResponse.json({
    'gatewayRunning': raw.any((p) => isTrue(p['gateway_running'])),
    'platforms': [for (final p in raw) ?_platform(p)],
    'available': [for (final c in arr(res['available'])) ?_catalog(obj(c))],
  });
}

/// What a save asks of the user afterwards. Hermes tries to apply a save to
/// the running gateway itself (`live.applied`); when it could not, only a
/// restart does. A platform still missing credentials needs setup instead.
Map<String, Object?> _saved(Obj res) {
  final live = obj(res['live']);
  final applied = res.containsKey('live')
      ? isTrue(live['applied'])
      : isTrue(res['hot_served']);
  final state = str(live['state']);
  return {
    'restartNeeded': !applied && state != 'not_configured',
    'state': state,
    'detail': redact(str(live['detail'])),
  };
}

void _checkKey(String key) {
  if (!_envKey.hasMatch(key)) {
    throw invalid(
      'not a setting name: ${key.length > 40 ? key.substring(0, 40) : key}',
    );
  }
}

/// `PUT /bots/{id}/messaging/{platform}`: on or off, set fields, clear
/// fields.
Future<HermesResponse> updateMessagingPlatform(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final platform = _checkPlatform(req.param('platform'));
  final input = req.jsonBody;
  final env = <String, String>{};
  for (final MapEntry(:key, :value) in obj(input['values']).entries) {
    _checkKey(key);
    final v = str(value) ?? '';
    if (v.length > _maxValue) throw invalid('$key is too long');
    // Empty keeps what is there (Hermes skips it too); clearing is `clear`.
    if (v.trim().isNotEmpty) env[key] = v.trim();
  }
  final clear = strings(input['clear']);
  clear.forEach(_checkKey);
  final res = obj(
    await ctx.rest.send(
      'PUT',
      '/api/messaging/platforms/$platform',
      bot: bot,
      body: {
        'env': env,
        'clear_env': clear,
        'profile': bot,
        if (input['enabled'] is bool) 'enabled': input['enabled'],
      },
      timeout: _slow,
    ),
  );
  return HermesResponse.json(_saved(res));
}

/// `DELETE /bots/{id}/messaging/{platform}`: off, and every saved setting
/// cleared.
Future<HermesResponse> removeMessagingPlatform(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final platform = _checkPlatform(req.param('platform'));
  final p = arr((await _platformsOf(ctx, bot))['platforms'])
      .map(obj)
      .where((x) => str(x['id']) == platform)
      .firstOrNull;
  if (p == null) {
    throw const HermesProblem(
      404,
      'platform_not_found',
      'no messaging platform with this ID',
    );
  }
  final clear = [
    for (final f in arr(p['env_vars']).map(obj))
      if (isTrue(f['is_set'])) ?str(f['key']),
  ];
  final res = obj(
    await ctx.rest.send(
      'PUT',
      '/api/messaging/platforms/$platform',
      bot: bot,
      body: {
        'enabled': false,
        'env': const <String, String>{},
        'clear_env': clear,
        'profile': bot,
      },
      timeout: _slow,
    ),
  );
  return HermesResponse.json(_saved(res));
}

/// `POST /bots/{id}/messaging/{platform}/test`: Hermes's own verdict on the
/// connection and on who can reach the bot.
Future<HermesResponse> testMessagingPlatform(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final platform = _checkPlatform(req.param('platform'));
  final res = obj(
    await ctx.rest.post(
      '/api/messaging/platforms/$platform/test',
      bot: bot,
      timeout: const Duration(seconds: 30),
    ),
  );
  return HermesResponse.json({
    'ok': isTrue(res['ok']),
    'state': str(res['state']),
    'message': redact(str(res['message'])) ?? '',
    'posture': str(res['auth_posture']),
  });
}

/// `POST /bots/{id}/messaging/catalog/{name}/install`: adds a platform from
/// Hermes's catalog to the bot.
Future<HermesResponse> installMessagingPlatform(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final name = req.param('name');
  if (!_catalogName.hasMatch(name)) throw invalid('not a catalog name');
  final res = obj(
    await ctx.rest.post(
      '/api/messaging/catalog/${Uri.encodeComponent(name)}/install',
      bot: bot,
      body: {'profile': bot},
      timeout: const Duration(minutes: 3),
    ),
  );
  return HermesResponse.json({
    'ok': isTrue(res['ok']),
    'platforms': [
      for (final p in strings(res['platforms']))
        if (!internalPlatforms.contains(p)) p,
    ],
    'error': redact(str(res['error'])),
  });
}

/// Whether [e] is Hermes saying an item is gone (410).
bool isGone(Object e) => e is HermesHttpError && e.status == 410;
