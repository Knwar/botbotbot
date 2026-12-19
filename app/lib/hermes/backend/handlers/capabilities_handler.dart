import '../../../core/version.dart';
import '../../hermes_errors.dart';
import '../../push/push_registrar.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';

/// The Hermes versions this app is tested with (the pinned image).
const testedHermesMin = '1.0.3';
const testedHermesMax = '1.0.3';

/// Where [version] stands against the tested range (the contract's
/// `Capabilities.hermes.standing`).
String hermesStanding(String? version) {
  if (version == null || version.isEmpty || version == 'unknown') {
    return 'unknown';
  }
  if (compareVersions(version, testedHermesMin) < 0) return 'older';
  if (compareVersions(version, testedHermesMax) > 0) return 'newer';
  return 'tested';
}

/// How long the probed feature list is kept.
const featuresMaxAge = Duration(minutes: 5);

/// Each feature's own read route on the dashboard API: present (2xx) or not
/// (404 on a Hermes without it). The companion probed the same routes
/// (`hermes/connection.ts`).
const _featureRoutes = <String, String>{
  'management': '/api/profiles',
  'tasks': '/api/cron/jobs',
  'local_models': '/api/providers/custom-endpoints',
  'messaging': '/api/messaging/platforms/signature',
  'integrations': '/api/mcp/servers',
  'webhooks': '/api/webhooks',
  'usage': '/api/analytics/usage',
  'voice': '/api/audio/voice-config',
  'library': '/api/files',
};

/// `GET /capabilities`: Hermes's version (`/api/status`) and what it has,
/// probed: the app channel (`runtime.describe` on `/api/ws`) for chat and
/// approvals, the dashboard routes for the rest.
///
/// `companionVersion` is `hermes-direct` (no companion); `chatTransport`
/// stays `chat_stream` until chat moves to `/api/ws`; `push` and `ntfyUrl`
/// come from Hermes's mobile connector (`pushCapability`).
Future<HermesResponse> getCapabilities(
  HermesContext ctx,
  HermesRequest req,
) async {
  final status = await ctx.rest.get('/api/status');
  final s = status is Map ? status : const <String, Object?>{};
  final version = s['version'] is String ? s['version'] as String : 'unknown';
  final standing = hermesStanding(version);
  final cached = ctx.cache.peek<({DateTime at, List<Object?> list})>(
    _featuresKey,
  );
  final List<Object?> features;
  if (cached != null && ctx.now().difference(cached.at) < featuresMaxAge) {
    features = cached.list;
  } else {
    final probed = await _probe(ctx);
    features = probed.list;
    // A probe that got no answer is not kept: the next call asks again.
    if (probed.complete) {
      ctx.cache.put(_featuresKey, (at: ctx.now(), list: features));
    }
  }
  final push = await pushCapability(ctx);
  return HermesResponse.json({
    'apiVersion': supportedApiVersion,
    'companionVersion': 'hermes-direct',
    'minAppVersion': '0.0.0',
    'hermes': {
      'version': version,
      'testedRange': {
        'min': testedHermesMin,
        'max': testedHermesMax,
        'provisional': false,
      },
      'inRange': standing == 'tested',
      'standing': standing,
    },
    'features': {
      'runs': true,
      'approvals': true,
      'clarify': true,
      'chatTransport': 'chat_stream',
      'push': push.push,
      'ntfyUrl': push.ntfyUrl,
      'hermes': features,
    },
  });
}

const _featuresKey = 'capabilities.features';

Future<({List<Object?> list, bool complete})> _probe(HermesContext ctx) async {
  final out = <String, Map<String, Object?>>{};
  var complete = true;
  void set(String id, bool available, String? reason) => out[id] = {
    'id': id,
    'available': available,
    'reason': available ? null : reason,
  };

  Future<void> socket() async {
    try {
      final d = await ctx.socket.callMap(
        'runtime.describe',
        null,
        const Duration(seconds: 8),
      );
      final caps = [
        for (final c in (d['capabilities'] as List?) ?? const []) '$c',
      ];
      // Durable admission is what lets a reply keep running and be caught
      // up after the phone drops (`session.events.since`).
      final chat = caps.contains('durable-admission-v1');
      set('chat', chat, 'this Hermes does not offer chat to apps');
      set(
        'approvals',
        chat,
        'this Hermes cannot send approval requests to apps',
      );
    } on HermesSignedOut {
      rethrow;
    } on HermesException catch (e) {
      if (e is! HermesRpcError) complete = false;
      set('chat', false, 'the app channel cannot be reached (${e.message})');
      set('approvals', false, 'the app channel cannot be reached');
    }
  }

  Future<void> route(String id, String path) async {
    try {
      final code = await ctx.rest.probe(
        path,
        bot: path == '/api/cron/jobs' ? defaultBotId : null,
        query: path == '/api/analytics/usage' ? {'days': 1} : null,
      );
      set(
        id,
        code >= 200 && code < 300,
        code == 404
            ? 'this Hermes version does not have it'
            : code == 403
            ? 'Hermes refused the sign-in'
            : 'Hermes answered $code',
      );
    } on HermesSignedOut {
      rethrow;
    } on HermesException catch (e) {
      complete = false;
      set(id, false, 'Hermes cannot be reached (${e.message})');
    }
  }

  Future<void> files() async {
    try {
      // No path: 400 or 422 means the route is there; 404 means this Hermes
      // cannot send files.
      final code = await ctx.rest.probe('/api/files/download');
      set(
        'files',
        code != 404 && code != 403,
        code == 404
            ? 'this Hermes version cannot send files'
            : 'Hermes refused the sign-in',
      );
    } on HermesSignedOut {
      rethrow;
    } on HermesException catch (e) {
      complete = false;
      set('files', false, 'Hermes cannot be reached (${e.message})');
    }
  }

  // Signed out: the call answers 401 at once.
  await Future.wait(eagerError: true, [
    socket(),
    files(),
    for (final e in _featureRoutes.entries) route(e.key, e.value),
  ]);
  const order = [
    'chat',
    'approvals',
    'management',
    'tasks',
    'local_models',
    'files',
    'library',
    'messaging',
    'integrations',
    'webhooks',
    'usage',
    'voice',
  ];
  return (
    list: <Object?>[for (final id in order) ?out[id]],
    complete: complete,
  );
}
