import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import '../integrations/hermes_json.dart';
import 'platforms.dart';

/// DM pairing: when someone the bot does not know messages it on a platform
/// (Telegram, WhatsApp, ...), Hermes answers with a code and keeps a pending
/// request in the profile's pairing store (`/api/pairing?profile=<bot>`) for
/// an hour. An approved user may talk to the bot from then on.
///
/// The `botbotbot` Hermes plugin pushes a new request to the phone; the app
/// reads the stores itself (no companion keeps a copy). Hermes has no
/// per-request deny: Deny is the app's, kept on Hermes in the profile's
/// `ui_meta` under [deniedKey] (so every phone sees it), and the request
/// leaves Needs you until Hermes drops it.

/// The `ui_meta` key (Hermes merges `ui_meta` key by key) holding
/// `{"denied": [{"platform", "requestId", "at"}]}`, `at` in epoch ms.
const deniedKey = 'botbotbot-pairing';

/// Denials older than this are dropped (Hermes's requests live an hour).
const _deniedFor = Duration(hours: 3);

final _platform = RegExp(r'^[a-z0-9][a-z0-9_]{0,63}$');
final _requestId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

typedef _Pending = ({
  String platform,
  String requestId,
  String userId,
  String userName,
  int ageMinutes,
});

List<_Pending> _pendingOf(Obj res) =>
    [
          for (final p in arr(res['pending']).map(obj))
            (
              platform: str(p['platform']) ?? '',
              requestId: str(p['request_id']) ?? '',
              userId: str(p['user_id']) ?? '',
              userName: str(p['user_name']) ?? '',
              ageMinutes: intOf(p['age_minutes']) ?? 0,
            ),
        ]
        .where(
          // Legacy entries (no request ID) can only be approved by the code the
          // user relays.
          (p) =>
              _platform.hasMatch(p.platform) &&
              !internalPlatforms.contains(p.platform) &&
              _requestId.hasMatch(p.requestId),
        )
        .toList();

String _pairKey(String platform, String requestId) =>
    '$platform\u0000$requestId';

/// The bot's denials still in force, from its profile's `ui_meta`.
Future<List<Obj>> _denials(HermesContext ctx, String bot) async {
  final r = await ctx.socket.callMap('profiles.list', {
    'include_sessions': false,
  });
  final p = arr(r['profiles']).map(obj).where((p) {
    final id = p['is_default'] == true ? defaultBotId : str(p['name']);
    return id == bot;
  }).firstOrNull;
  final cutoff = ctx.now().subtract(_deniedFor).millisecondsSinceEpoch;
  return [
    for (final d in arr(obj(obj(p?['ui_meta'])[deniedKey])['denied']).map(obj))
      if ((intOf(d['at']) ?? 0) >= cutoff) d,
  ];
}

Future<Set<String>> _deniedSet(HermesContext ctx, String bot) async => {
  for (final d in await _denials(ctx, bot))
    _pairKey(str(d['platform']) ?? '', str(d['requestId']) ?? ''),
};

Map<String, Object?> _request(String bot, _Pending p, DateTime now) {
  // Hermes gives the age in whole minutes: the time is kept to the minute.
  final at = now.subtract(Duration(minutes: p.ageMinutes));
  final minute = DateTime.fromMillisecondsSinceEpoch(
    at.millisecondsSinceEpoch ~/ 60000 * 60000,
    isUtc: true,
  );
  return {
    'botId': bot,
    'platform': p.platform,
    'requestId': p.requestId,
    'userId': p.userId.length > 200 ? p.userId.substring(0, 200) : p.userId,
    'userName': p.userName.isEmpty ? null : p.userName,
    'firstSeenAt': minute.toIso8601String(),
  };
}

/// One bot's open requests (Hermes's pending, less the denied ones).
Future<List<Map<String, Object?>>> _open(
  HermesContext ctx,
  String bot,
  Obj res,
) async {
  final pending = _pendingOf(res);
  if (pending.isEmpty) return const [];
  final denied = await _deniedSet(ctx, bot);
  final now = ctx.now();
  return [
    for (final p in pending)
      if (!denied.contains(_pairKey(p.platform, p.requestId)))
        _request(bot, p, now),
  ];
}

/// `GET /pairing-requests`: every bot's requests waiting on the user, newest
/// first. A bot whose Hermes has no pairing store is skipped.
Future<HermesResponse> listPairingRequests(
  HermesContext ctx,
  HermesRequest req,
) async {
  final lists = await Future.wait([
    for (final bot in await botIds(ctx))
      () async {
        final Obj res;
        try {
          res = obj(await ctx.rest.get('/api/pairing', bot: bot));
        } on HermesHttpError catch (e) {
          if (e.status == 404) return const <Map<String, Object?>>[];
          rethrow;
        }
        return _open(ctx, bot, res);
      }(),
  ]);
  final all = [for (final l in lists) ...l]
    ..sort(
      (a, b) =>
          (b['firstSeenAt']! as String).compareTo(a['firstSeenAt']! as String),
    );
  return HermesResponse.json(all);
}

/// `GET /bots/{id}/messaging/access`: who asked and who may talk to the bot.
Future<HermesResponse> getBotAccess(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final res = obj(await ctx.rest.get('/api/pairing', bot: bot));
  return HermesResponse.json({
    'pending': await _open(ctx, bot, res),
    'approved': [
      for (final u in arr(res['approved']).map(obj))
        if (str(u['platform']) case final platform?
            when platform.isNotEmpty && !internalPlatforms.contains(platform))
          if (text(u['user_id']) case final userId?)
            {
              'platform': platform,
              'userId': userId,
              'userName': text(u['user_name']),
              'approvedAt': isoOf(u['approved_at']),
            },
    ],
  });
}

({String platform, String id}) _answer(HermesRequest req, String idKey) {
  final body = req.jsonBody;
  final platform = field(body, 'platform');
  final id = str(body[idKey]) ?? '';
  if (!_platform.hasMatch(platform)) throw invalid('not a platform');
  if (id.trim().isEmpty || id.length > 200) {
    throw invalid(idKey == 'userId' ? 'not a user' : 'not a request');
  }
  return (platform: platform, id: id);
}

/// `POST /bots/{id}/messaging/access/approve`. A request Hermes no longer
/// has is 410 `expired`.
Future<HermesResponse> approvePairing(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final a = _answer(req, 'requestId');
  if (!_requestId.hasMatch(a.id)) throw invalid('not a request');
  try {
    await ctx.rest.post(
      '/api/pairing/approve',
      bot: bot,
      body: {'platform': a.platform, 'request_id': a.id, 'profile': bot},
    );
  } on HermesHttpError catch (e) {
    if (e.status != 404) rethrow;
    throw const HermesProblem(
      410,
      'expired',
      'this request has expired; ask them to message the bot again',
    );
  }
  return const HermesResponse.noContent();
}

/// `POST /bots/{id}/messaging/access/deny`: the request leaves Needs you on
/// every phone and is never approved; Hermes drops it when it expires.
Future<HermesResponse> denyPairing(HermesContext ctx, HermesRequest req) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final a = _answer(req, 'requestId');
  if (!_requestId.hasMatch(a.id)) throw invalid('not a request');
  final kept = [
    for (final d in await _denials(ctx, bot))
      if (_pairKey(str(d['platform']) ?? '', str(d['requestId']) ?? '') !=
          _pairKey(a.platform, a.id))
        d,
  ];
  final denied = [
    ...kept.skip(kept.length > 49 ? kept.length - 49 : 0),
    {
      'platform': a.platform,
      'requestId': a.id,
      'at': ctx.now().millisecondsSinceEpoch,
    },
  ];
  final r = await ctx.socket.callMap('profiles.configure', {
    'name': bot,
    'ui_meta': {
      deniedKey: {'denied': denied},
    },
  });
  if (obj(r['applied'])['ui_meta'] == false) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not save the answer',
    );
  }
  return const HermesResponse.noContent();
}

/// `POST /bots/{id}/messaging/access/revoke`.
Future<HermesResponse> revokePairing(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = (await requireBot(ctx, req.param('id'))).id;
  final a = _answer(req, 'userId');
  await ctx.rest.post(
    '/api/pairing/revoke',
    bot: bot,
    body: {'platform': a.platform, 'user_id': a.id, 'profile': bot},
  );
  return const HermesResponse.noContent();
}
