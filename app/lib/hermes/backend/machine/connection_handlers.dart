import '../../auth/hermes_credential.dart';
import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../bots/bot_meta.dart';
import '../bots/bot_plugins.dart';
import '../bots/hermes_json.dart';
import '../handlers/capabilities_handler.dart';
import '../hermes_backend.dart';

/// Your Hermes, answered from the phone's own sign-in to the machine.
///
/// With no companion, the app talks to Hermes's Web Access itself: there is
/// no API server to check or fix, and nothing to give leave for (the app
/// writes model servers to every bot; there is no companion for an MCP
/// sign-in to come back to), so `checks` has no `api_server` row and
/// `consents` is empty. Signing in again happens on the sign-in screen the
/// app returns to when signed out, so the sign-in calls here (token,
/// password, browser) stay unmoved; signing out is moved.
const connectionHandlers = <String, HermesHandler>{
  'GET /hermes/connection': getHermesConnection,
  'DELETE /hermes/connection/sign-in': signOutOfHermes,
  'POST /hermes/connection/fixes/{fix}': fixHermes,
};

typedef _Check = ({String id, String status, String? detail});

String? _short(String? s) =>
    s == null || s.length <= 300 ? s : s.substring(0, 300);

/// `GET /hermes/connection`.
Future<HermesResponse> getHermesConnection(
  HermesContext ctx,
  HermesRequest req,
) async {
  final r = await Future.wait<Object?>([
    ctx.rest.get('/api/health'),
    ctx.rest.get('/api/auth/me'),
    ctx.rest.get('/api/config', bot: defaultBotId),
    ctx.rest.get('/api/auth/providers'),
    ctx.rest.credentials.read(),
    getCapabilities(ctx, req),
    botIds(ctx),
  ]);
  final health = jMap(r[0]);
  final me = jMap(r[1]);
  final cfg = jMap(r[2]);
  final credential = r[4] as HermesCredential?;
  final caps = jMap((r[5]! as HermesResponse).json);
  final version =
      jStr(health['version']) ?? jStr(jMap(caps['hermes'])['version']);
  final standing = hermesStanding(version);
  final approvals = jStr(jMap(cfg['approvals'])['mode']);
  final multiplex = jMap(cfg['gateway'])['multiplex_profiles'];
  final bots = r[6]! as List<String>;

  final checks = <_Check>[
    (id: 'reachable', status: 'ok', detail: ctx.address),
    (
      id: 'web_access',
      status: 'ok',
      detail: health['auth_required'] == false
          ? 'no sign-in required (loopback)'
          : 'sign-in required',
    ),
    (
      id: 'signed_in',
      status: 'ok',
      detail: jText(me['display_name']) ?? jText(me['provider']),
    ),
    (
      id: 'version',
      status: switch (standing) {
        'tested' => 'ok',
        'older' => 'missing',
        'unknown' => 'unknown',
        _ => 'warn',
      },
      detail: standing == 'tested'
          ? version
          : '${version ?? 'unknown'} ($standing)',
    ),
    (
      id: 'approvals',
      status: approvals == null
          ? 'unknown'
          : approvals == 'manual' || approvals == 'smart'
          ? 'ok'
          : 'warn',
      detail: approvals,
    ),
    // Other bots: one gateway serves them all only with
    // gateway.multiplex_profiles.
    (
      id: 'other_bots',
      status: multiplex == true || bots.length < 2
          ? 'ok'
          : multiplex == false
          ? 'warn'
          : 'unknown',
      detail: multiplex == false && bots.length > 1
          ? bots.where((b) => b != defaultBotId).join(', ')
          : null,
    ),
  ];

  final ready = await Future.wait([
    for (final b in bots) missingBotPlugins(ctx, b),
  ]);
  return HermesResponse.json({
    'mode': 'remote',
    'webUrl': ctx.address,
    'apiUrl': ctx.address,
    'version': version,
    'versionStanding': standing,
    'signIn': {
      'kind': switch (credential?.kind) {
        HermesSignInKind.browser => 'browser',
        HermesSignInKind.token => 'token',
        _ => 'password',
      },
      'signedIn': true,
      'fromEnv': false,
      'user': jText(me['display_name']) ?? credential?.userId,
      'provider': jText(me['provider']) ?? credential?.provider,
      'expiresAt': credential?.expiresAt?.toUtc().toIso8601String(),
      'providers': [
        for (final p in jMaps(jMap(r[3])['providers']))
          if (jStr(p['name']) != null)
            {
              'name': jStr(p['name']),
              'displayName': jStr(p['display_name']) ?? jStr(p['name']),
              'password': p['supports_password'] == true,
            },
      ],
      'webPublicUrl': ctx.address,
    },
    'checks': [
      for (final c in checks)
        {'id': c.id, 'status': c.status, 'detail': _short(c.detail)},
    ],
    'features': jList(jMap(caps['features'])['hermes']),
    'bots': [
      for (var i = 0; i < bots.length; i++)
        {
          'id': bots[i],
          'ready': ready[i].isEmpty,
          'problem': ready[i].isEmpty
              ? null
              : 'Install on the machine: '
                    '${ready[i].map((p) => installCommand(p, bots[i])).join(' ; ')}',
        },
    ],
    'consents': const <Object?>[],
  });
}

/// `DELETE /hermes/connection/sign-in`: ends this phone's sign-in on Hermes
/// and forgets it; the app goes back to its sign-in screen.
Future<HermesResponse> signOutOfHermes(
  HermesContext ctx,
  HermesRequest req,
) async {
  final credential = await ctx.rest.credentials.read();
  if (credential != null) {
    try {
      await ctx.rest.signIn.signOut(credential);
    } on HermesException {
      // Forgotten here all the same; Hermes ends it when it expires.
    }
  }
  await ctx.rest.credentials.clear();
  ctx.rest.reportSignedOut();
  return const HermesResponse.noContent();
}

/// `POST /hermes/connection/fixes/{fix}`: `approvals` (approvals.mode
/// manual) and `multiplex` (gateway.multiplex_profiles on, then a gateway
/// restart). `api_server` is not needed: the app does not use the API
/// server.
Future<HermesResponse> fixHermes(HermesContext ctx, HermesRequest req) async {
  if (req.jsonBody['confirm'] != true) {
    throw const HermesProblem(
      400,
      'confirm_required',
      'This changes your Hermes settings; send confirm: true after the user '
          'agreed',
    );
  }
  switch (req.param('fix')) {
    case 'approvals':
      await ctx.rest.put(
        '/api/config',
        bot: defaultBotId,
        body: {
          'config': {
            'approvals': {'mode': 'manual'},
          },
        },
      );
      return const HermesResponse.json({'restarting': false});
    case 'multiplex':
      await ctx.rest.put(
        '/api/config',
        bot: defaultBotId,
        body: {
          'config': {
            'gateway': {'multiplex_profiles': true},
          },
        },
      );
      await ctx.rest.post('/api/gateway/restart', bot: defaultBotId);
      return const HermesResponse.json({'restarting': true});
    case 'api_server':
      throw const HermesProblem(
        409,
        'not_needed',
        'The app talks to Hermes directly; it does not use the API server',
      );
    default:
      throw const HermesProblem(404, 'fix_not_found', 'no such fix');
  }
}
