import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'hermes_json.dart';

/// Skills, across bots: each bot is a Hermes profile with its own list
/// (`/api/skills?profile=`), merged here by name with the bots that have
/// each one, and which have it on.

/// `GET /skills`: your own skills first, then the bundled ones.
Future<HermesResponse> listSkills(HermesContext ctx, HermesRequest req) async {
  final bots = await botIds(ctx);
  final lists = await Future.wait(
    bots.map((b) async => (b, arr(await ctx.rest.get('/api/skills', bot: b)))),
  );
  final merged = <String, Map<String, Object?>>{};
  for (final (bot, skills) in lists) {
    for (final s in skills.map(obj)) {
      final name = str(s['name']);
      if (name == null) continue;
      final m = merged.putIfAbsent(
        name,
        () => {
          'name': name,
          'description': str(s['description']) ?? '',
          'category': str(s['category']),
          'provenance': str(s['provenance']),
          'enabledFor': <String>[],
          'installedFor': <String>[],
        },
      );
      (m['installedFor']! as List<String>).add(bot);
      if (isTrue(s['enabled'])) (m['enabledFor']! as List<String>).add(bot);
    }
  }
  int bundled(Map<String, Object?> s) => s['provenance'] == 'bundled' ? 1 : 0;
  final out = merged.values.toList()
    ..sort((a, b) {
      final c = bundled(a) - bundled(b);
      return c != 0
          ? c
          : (a['name']! as String).compareTo(b['name']! as String);
    });
  return HermesResponse.json(out);
}

/// `PUT /skills/{name}`: on or off for the bots asked for (all when none).
Future<HermesResponse> setSkill(HermesContext ctx, HermesRequest req) async {
  final name = req.param('name');
  checkName(name);
  final body = req.jsonBody;
  final enabled = isTrue(body['enabled']);
  for (final b in await botsFor(ctx, body['bots'])) {
    await ctx.rest.put(
      '/api/skills/toggle',
      bot: b,
      body: {'name': name, 'enabled': enabled, 'profile': b},
    );
  }
  return const HermesResponse.noContent();
}

/// `GET /skills-hub`: Hermes's featured hub skills, or a search.
Future<HermesResponse> searchSkillsHub(
  HermesContext ctx,
  HermesRequest req,
) async {
  final q = (req.queryParam('q') ?? '').trim();
  if (q.isEmpty) {
    final res = obj(
      await ctx.rest.get('/api/skills/hub/sources', bot: defaultBotId),
    );
    return HermesResponse.json([for (final s in arr(res['featured'])) _hub(s)]);
  }
  final res = obj(
    await ctx.rest.get(
      '/api/skills/hub/search',
      bot: defaultBotId,
      query: {
        'q': q.length > 200 ? q.substring(0, 200) : q,
        'source': 'all',
        'limit': 30,
      },
      timeout: const Duration(seconds: 45),
    ),
  );
  return HermesResponse.json([for (final s in arr(res['results'])) _hub(s)]);
}

Map<String, Object?> _hub(Object? x) {
  final s = obj(x);
  return {
    'name': str(s['name']) ?? '',
    'description': str(s['description']) ?? '',
    'identifier': str(s['identifier']) ?? '',
    'source': str(s['source']),
    'trustLevel': str(s['trust_level']),
    'tags': strings(s['tags']),
  };
}

final _identifier = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:@/+-]{0,299}$');

/// `POST /skills-hub/install`: starts Hermes's install for each bot (it runs
/// in the background on the machine).
Future<HermesResponse> installHubSkill(
  HermesContext ctx,
  HermesRequest req,
) async {
  final body = req.jsonBody;
  final identifier = field(body, 'identifier');
  if (!_identifier.hasMatch(identifier)) {
    throw invalid('not a skill identifier');
  }
  final started = <String>[];
  for (final b in await botsFor(ctx, body['bots'])) {
    await ctx.rest.post(
      '/api/skills/hub/install',
      bot: b,
      body: {'identifier': identifier, 'profile': b},
    );
    started.add(b);
  }
  return HermesResponse.json({'started': started}, status: 202);
}
