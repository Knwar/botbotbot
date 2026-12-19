import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../handlers/bots_handler.dart' show uiMetaKey;
import '../hermes_backend.dart';
import 'hermes_json.dart';

/// A bot id the contract accepts (Hermes's profile names are stricter:
/// lower case; it refuses the others itself).
final botIdPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$');

/// Hermes's profile rows (`profiles.list` on `/api/ws`, which carries
/// `ui_meta`, `ui_meta_revisions` and `has_avatar`), by bot id.
Future<Map<String, Map<String, Object?>>> profileRows(HermesContext ctx) async {
  final r = await ctx.socket.callMap('profiles.list', {
    'include_sessions': false,
  });
  return {
    for (final p in jMaps(r['profiles']))
      if (p['name'] is String)
        (p['is_default'] == true ? defaultBotId : p['name']! as String): p,
  };
}

/// The bot ids, `default` first.
Future<List<String>> botIds(HermesContext ctx) async {
  final ids = (await profileRows(ctx)).keys.toList()..sort();
  ids
    ..remove(defaultBotId)
    ..insert(0, defaultBotId);
  return ids;
}

/// The profile row of [bot], or 404 `bot_not_found`.
Future<Map<String, Object?>> profileRow(HermesContext ctx, String bot) async {
  final row = (await profileRows(ctx))[bot];
  if (row == null) throw const HermesProblem(404, 'bot_not_found');
  return row;
}

/// [bot] must exist (404 `bot_not_found` otherwise).
Future<void> requireBot(HermesContext ctx, String bot) =>
    profileRow(ctx, bot).then((_) {});

/// The app's settings of [bot] (`ui_meta.botbotbot`).
Map<String, Object?> botMetaOf(Map<String, Object?> row) =>
    jMap(jMap(row['ui_meta'])[uiMetaKey]);

/// Changes one `ui_meta` key of [bot] (`profiles.configure`): reads it,
/// lets [change] edit a copy, and writes it back only if no one else wrote
/// it meanwhile (Hermes's per-key revision); else reads again, three times.
/// Other keys, and other fields of the key, stay as they are.
Future<Map<String, Object?>> updateUiMeta(
  HermesContext ctx,
  String bot,
  void Function(Map<String, Object?> value) change, {
  String key = uiMetaKey,
}) async {
  for (var attempt = 0; attempt < 3; attempt++) {
    final row = await profileRow(ctx, bot);
    final value = {...jMap(jMap(row['ui_meta'])[key])};
    change(value);
    final revision = jNum(jMap(row['ui_meta_revisions'])[key])?.toInt() ?? 0;
    final r = await ctx.socket.callMap('profiles.configure', {
      'name': bot,
      'ui_meta': {key: value},
      'ui_meta_expected_revisions': {key: revision},
    });
    final applied = jMap(r['applied']);
    if (applied['ui_meta'] == true) return value;
    if (applied['ui_meta_conflicts'] == null) {
      throw const HermesProblem(
        502,
        'hermes_error',
        'Hermes did not save the bot settings',
      );
    }
  }
  throw const HermesProblem(
    409,
    'conflict',
    'the bot settings changed while saving; try again',
  );
}

/// [bot]'s home folder on the machine (Hermes's profile `path`).
Future<String> botHome(HermesContext ctx, String bot) async {
  final path = jText((await profileRow(ctx, bot))['path']);
  if (path == null) {
    throw const HermesProblem(
      502,
      'hermes_error',
      'Hermes did not say where the bot lives',
    );
  }
  return path;
}

/// Runs [call]; an unknown profile (`HermesRpcError` 4064) answers 404
/// `bot_not_found`.
Future<T> asBot<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on HermesRpcError catch (e) {
    if (e.code == 4064) throw const HermesProblem(404, 'bot_not_found');
    rethrow;
  }
}

typedef ProfileModel = ({String provider, String model, String description});

/// Each profile's own model (`/api/profiles`), by bot id.
Future<Map<String, ProfileModel>> profileModels(HermesContext ctx) async {
  final r = jMap(await ctx.rest.get('/api/profiles'));
  return {
    for (final p in jMaps(r['profiles']))
      if (jStr(p['name']) != null)
        (p['is_default'] == true ? defaultBotId : p['name']! as String): (
          provider: jStr(p['provider']) ?? '',
          model: jStr(p['model']) ?? '',
          description: jStr(p['description']) ?? '',
        ),
  };
}
