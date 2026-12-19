import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import '../integrations/hermes_json.dart';

/// Webhooks: outside services start a bot run by POSTing to Hermes's webhook
/// listener (port 8644 by default), signed with the route's secret.
///
/// The listener runs in the gateway and serves the main bot's routes, so the
/// app manages those only (as the companion did). Where outside services
/// reach it is the listener's own address, as Hermes reports it
/// (`platforms.webhook.extra.host` and `port`): a loopback or any-address
/// listener has no address the app could give out, so `url` and
/// `publicBaseUrl` stay null and the app explains how to publish the port.

const _home = defaultBotId;
final _name = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');

/// Hermes's listener address when outside services could use it, else null.
String? reachableBase(String? baseUrl) {
  final u = baseUrl == null ? null : Uri.tryParse(baseUrl);
  if (u == null || u.host.isEmpty) return null;
  const local = {'localhost', '127.0.0.1', '::1', '0.0.0.0', '::'};
  if (local.contains(u.host)) return null;
  return baseUrl!.replaceAll(RegExp(r'/+$'), '');
}

int _portOf(String? baseUrl) {
  final u = baseUrl == null ? null : Uri.tryParse(baseUrl);
  return u != null && u.hasPort ? u.port : 8644;
}

Map<String, Object?> _subscription(
  Obj s,
  String? base,
  Map<String, String> lastRuns,
) {
  final name = str(s['name']) ?? '';
  return {
    'name': name,
    'description': str(s['description']) ?? '',
    'prompt': str(s['prompt']) ?? '',
    'deliver': str(s['deliver']) ?? 'log',
    'deliverOnly': isTrue(s['deliver_only']),
    'events': strings(s['events']),
    'signature': str(s['signature']),
    'createdAt': isoOf(s['created_at']),
    'enabled': s['enabled'] != false,
    'secretSet': isTrue(s['secret_set']),
    'path': '/webhooks/$name',
    'url': base == null ? null : '$base/webhooks/${Uri.encodeComponent(name)}',
    'botId': _home,
    'lastRunAt': lastRuns[name],
  };
}

/// Recent webhook runs: Hermes keeps each delivery's run as a session with
/// source `webhook` and user `webhook:<route>`. One call per bot.
Future<List<Map<String, Object?>>> webhookRuns(
  HermesContext ctx, {
  int limit = 20,
}) async {
  final lists = await Future.wait([
    for (final bot in await botIds(ctx))
      () async {
        try {
          final res = obj(
            await ctx.rest.get(
              '/api/sessions',
              bot: bot,
              query: {'source': 'webhook', 'limit': limit, 'order': 'recent'},
            ),
          );
          return [
            for (final s in arr(res['sessions']).map(obj))
              if (str(s['source']) == 'webhook') (bot: bot, s: s),
          ];
        } on HermesException {
          return const <({String bot, Obj s})>[];
        }
      }(),
  ]);
  final runs = <Map<String, Object?>>[];
  for (final (:bot, :s) in lists.expand((l) => l)) {
    final user = str(s['user_id']) ?? '';
    final started = isoOf(s['started_at']) ?? isoOf(s['last_active']);
    final id = str(s['id']) ?? '';
    if (id.isEmpty || started == null) continue;
    final preview = str(s['preview']) ?? '';
    runs.add({
      'botId': bot,
      'route': user.startsWith('webhook:')
          ? user.substring('webhook:'.length)
          : (str(s['title']) ?? ''),
      'sessionId': id,
      'title': str(s['title']),
      'startedAt': started,
      'endedAt': isoOf(s['ended_at']),
      'preview': preview.isEmpty
          ? null
          : (preview.length > 300 ? preview.substring(0, 300) : preview),
    });
  }
  runs.sort(
    (a, b) => (b['startedAt']! as String).compareTo(a['startedAt']! as String),
  );
  return runs.take(limit).toList();
}

/// `GET /webhooks`.
Future<HermesResponse> getWebhooks(HermesContext ctx, HermesRequest req) async {
  final (res, runs) = await (
    ctx.rest.get('/api/webhooks', bot: _home),
    webhookRuns(ctx),
  ).wait;
  final r = obj(res);
  final baseUrl = str(r['base_url']);
  final base = reachableBase(baseUrl);
  final lastRuns = <String, String>{};
  for (final run in runs) {
    if (run['botId'] == _home) {
      lastRuns.putIfAbsent(
        run['route']! as String,
        () => run['startedAt']! as String,
      );
    }
  }
  return HermesResponse.json({
    'enabled': isTrue(r['enabled']),
    'botId': _home,
    'publicBaseUrl': base,
    'listenerPort': _portOf(baseUrl),
    'subscriptions': [
      for (final s in arr(r['subscriptions']).map(obj))
        _subscription(s, base, lastRuns),
    ],
    'runs': runs,
  });
}

/// `POST /webhooks/enable`: turns Hermes's webhook listener on (Hermes
/// restarts the gateway when it can).
Future<HermesResponse> enableWebhooks(
  HermesContext ctx,
  HermesRequest req,
) async {
  final res = obj(await ctx.rest.post('/api/webhooks/enable', bot: _home));
  return HermesResponse.json({
    'enabled': true,
    'restartRequired': res['needs_restart'] == true,
  });
}

String _checkName(String name) {
  final n = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
  if (!_name.hasMatch(n)) {
    throw invalid('name: lowercase letters, digits, - and _ (up to 64)');
  }
  return n;
}

/// `POST /webhooks`: a new route; its secret is in this answer only.
Future<HermesResponse> createWebhook(
  HermesContext ctx,
  HermesRequest req,
) async {
  final input = req.jsonBody;
  final name = _checkName(str(input['name']) ?? '');
  final prompt = field(input, 'prompt');
  final deliverOnly = isTrue(input['deliverOnly']);
  if (prompt.isEmpty && !deliverOnly) {
    throw invalid('prompt must not be empty');
  }
  final deliver = str(input['deliver']) ?? 'log';
  if (deliverOnly && deliver == 'log') {
    throw invalid('sending the payload on as it is needs somewhere to send it');
  }
  final current = obj(await ctx.rest.get('/api/webhooks', bot: _home));
  if (!isTrue(current['enabled'])) {
    throw const HermesProblem(409, 'webhooks_off', 'Turn webhooks on first');
  }
  if (arr(current['subscriptions']).any((s) => str(obj(s)['name']) == name)) {
    throw const HermesProblem(
      409,
      'webhook_exists',
      'A webhook with this name exists',
    );
  }
  final description = field(input, 'description');
  final chatId = field(input, 'deliverChatId');
  final created = obj(
    await ctx.rest.post(
      '/api/webhooks',
      bot: _home,
      body: {
        'name': name,
        'prompt': prompt,
        'deliver': deliver,
        'deliver_only': deliverOnly,
        'events': [
          for (final e in strings(input['events']))
            if (e.trim().isNotEmpty) e.trim(),
        ],
        if (description.isNotEmpty) 'description': description,
        if (chatId.isNotEmpty) 'deliver_chat_id': chatId,
        'signature': ?str(input['signature']),
      },
    ),
  );
  final secret = str(created['secret']);
  if (secret == null) {
    throw const HermesProblem(
      502,
      'hermes_error',
      "Hermes did not return the webhook's secret",
    );
  }
  return HermesResponse.json({
    'webhook': _subscription(
      created,
      reachableBase(str(current['base_url'])),
      const {},
    ),
    'secret': secret,
  }, status: 201);
}

/// `PUT /webhooks/{name}/enabled`: a route off stays saved; Hermes refuses
/// its deliveries. No restart.
Future<HermesResponse> setWebhookEnabled(
  HermesContext ctx,
  HermesRequest req,
) async {
  final n = _checkName(req.param('name'));
  final res = obj(
    await ctx.rest.put(
      '/api/webhooks/${Uri.encodeComponent(n)}/enabled',
      bot: _home,
      body: {'enabled': isTrue(req.jsonBody['enabled'])},
    ),
  );
  return HermesResponse.json({
    'name': str(res['name']) ?? n,
    'enabled': res['enabled'] == true,
  });
}

/// `DELETE /webhooks/{name}`.
Future<HermesResponse> deleteWebhook(
  HermesContext ctx,
  HermesRequest req,
) async {
  final n = _checkName(req.param('name'));
  await ctx.rest.delete('/api/webhooks/${Uri.encodeComponent(n)}', bot: _home);
  return const HermesResponse.noContent();
}
