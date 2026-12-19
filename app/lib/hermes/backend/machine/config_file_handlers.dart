import 'dart:convert';

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../bots/bot_meta.dart';
import '../bots/hermes_json.dart';
import '../hermes_backend.dart';
import '../models/raw_config.dart';
import 'config_mask.dart';

/// A bot's config.yaml as text. The app sees it with secrets masked; a
/// save puts them back, replaces the file (`PUT /api/config/raw`), then
/// asks Hermes for its warnings (`/api/config/issues`).
///
/// Hermes keeps no history of saves, so the file as it was is kept first,
/// masked, in the bot's folder (`botbotbot/config-revisions/{id}.yaml`
/// under its home), the id being the time of the save in milliseconds; the last
/// 30 per bot.
const configFileHandlers = <String, HermesHandler>{
  'GET /config-file': getConfigFile,
  'PUT /config-file': putConfigFile,
  'GET /config-file/revisions': listConfigRevisions,
  'GET /config-file/revisions/{rid}': getConfigRevision,
};

const _maxRevisions = 30;
const _maxBytes = 256 * 1024;
final _revisionName = RegExp(r'^([1-9][0-9]{0,15})\.yaml$');

List<Map<String, Object?>> _issuesOf(Object? r) => [
  for (final i in jMaps(jMap(r)['issues']))
    {
      'severity': jStr(i['severity']) ?? 'warning',
      'message': jStr(i['message']) ?? '',
      'hint': jStr(i['hint']),
    },
];

Future<List<Map<String, Object?>>> _issues(HermesContext ctx, String bot) =>
    ctx.rest.get('/api/config/issues', bot: bot).then(_issuesOf);

Future<String> _botOf(HermesContext ctx, String? bot) async {
  final b = bot ?? defaultBotId;
  if (!botIdPattern.hasMatch(b)) {
    throw const HermesProblem(400, 'validation_failed', 'not a bot id');
  }
  await requireBot(ctx, b);
  return b;
}

Future<Map<String, Object?>> _file(HermesContext ctx, String bot) async {
  final r = await Future.wait<Object?>([
    readRawConfig(ctx, bot),
    _issues(ctx, bot),
  ]);
  final masked = maskConfig(r[0]! as String);
  return {
    'bot': bot,
    'yaml': masked.yaml,
    'maskedSecrets': masked.masked,
    'issues': r[1],
  };
}

/// `GET /config-file?bot=`.
Future<HermesResponse> getConfigFile(
  HermesContext ctx,
  HermesRequest req,
) async => HermesResponse.json(
  await _file(ctx, await _botOf(ctx, req.queryParam('bot'))),
);

// --- revisions ---

typedef _Revision = ({int id, String path, int size});

Future<String> _revisionsDir(HermesContext ctx, String bot) async =>
    '${await botHome(ctx, bot)}/botbotbot/config-revisions';

/// [bot]'s revisions, newest first.
Future<List<_Revision>> _revisions(HermesContext ctx, String bot) async {
  final Object? r;
  try {
    r = await ctx.rest.get(
      '/api/files',
      query: {'path': await _revisionsDir(ctx, bot)},
    );
  } on HermesHttpError catch (e) {
    if (e.status == 404) return const [];
    rethrow;
  }
  final out = <_Revision>[
    for (final e in jMaps(jMap(r)['entries']))
      if (e['is_directory'] != true && jStr(e['path']) != null)
        if (_revisionName.firstMatch(jStr(e['name']) ?? '') case final m?)
          (
            id: int.parse(m[1]!),
            path: jStr(e['path'])!,
            size: jNum(e['size'])?.toInt() ?? 0,
          ),
  ]..sort((a, b) => b.id.compareTo(a.id));
  return out;
}

/// Keeps [masked] (the file before a save) as [bot]'s newest revision.
Future<void> _keepRevision(HermesContext ctx, String bot, String masked) async {
  final dir = await _revisionsDir(ctx, bot);
  final before = await _revisions(ctx, bot);
  var id = ctx.now().millisecondsSinceEpoch;
  if (before.isNotEmpty && before.first.id >= id) id = before.first.id + 1;
  await ctx.rest.post(
    '/api/files/upload',
    body: {
      'path': '$dir/$id.yaml',
      'data_url': 'data:text/yaml;base64,${base64.encode(utf8.encode(masked))}',
      'overwrite': true,
    },
  );
  for (final old in before.skip(_maxRevisions - 1)) {
    try {
      await ctx.rest.delete('/api/files', body: {'path': old.path});
    } on HermesHttpError catch (e) {
      if (e.status != 404) rethrow;
    }
  }
}

String _iso(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

/// `GET /config-file/revisions?bot=`.
Future<HermesResponse> listConfigRevisions(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await _botOf(ctx, req.queryParam('bot'));
  return HermesResponse.json([
    for (final r in await _revisions(ctx, bot))
      {'id': r.id, 'savedAt': _iso(r.id), 'size': r.size},
  ]);
}

/// `GET /config-file/revisions/{rid}`: looked for in every bot's folder.
Future<HermesResponse> getConfigRevision(
  HermesContext ctx,
  HermesRequest req,
) async {
  final rid = int.tryParse(req.param('rid'));
  if (rid != null && rid > 0) {
    for (final bot in await botIds(ctx)) {
      final found = (await _revisions(
        ctx,
        bot,
      )).where((r) => r.id == rid).firstOrNull;
      if (found == null) continue;
      final r = jMap(
        await ctx.rest.get('/api/files/read', query: {'path': found.path}),
      );
      final data = jStr(r['data_url']) ?? '';
      final comma = data.indexOf(',');
      final text = comma < 0
          ? ''
          : utf8.decode(
              base64.decode(data.substring(comma + 1)),
              allowMalformed: true,
            );
      return HermesResponse.json({
        'id': rid,
        'bot': bot,
        // Kept masked; masked again in case it was written by hand.
        'yaml': maskConfig(text).yaml,
        'savedAt': _iso(rid),
      });
    }
  }
  throw const HermesProblem(404, 'revision_not_found', 'no such revision');
}

// --- saving ---

/// `PUT /config-file`: the placeholders get their secrets back; the file
/// as it was is kept as a revision; then Hermes's warnings, and a gateway
/// restart when asked.
Future<HermesResponse> putConfigFile(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = req.jsonBody;
  final bot = await _botOf(ctx, jStr(b['bot']));
  final yaml = b['yaml'];
  if (yaml is! String) {
    throw const HermesProblem(400, 'validation_failed', 'yaml is required');
  }
  if (utf8.encode(yaml).length > _maxBytes) {
    throw const HermesProblem(
      413,
      'payload_too_large',
      'config.yaml is too large',
    );
  }
  final current = await readRawConfig(ctx, bot);
  final text = restoreSecrets(yaml, current);
  if (text != current) {
    await _keepRevision(ctx, bot, maskConfig(current).yaml);
    await writeRawConfig(ctx, bot, text);
  }
  var restarted = false;
  if (b['restartGateway'] == true) {
    await ctx.rest.post('/api/gateway/restart', bot: defaultBotId);
    restarted = true;
  }
  return HermesResponse.json({
    ...await _file(ctx, bot),
    'restarted': restarted,
  });
}
