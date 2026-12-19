import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';

/// The bot ids (Hermes profile names; the default profile is `default`),
/// kept 30 seconds.
Future<List<String>> chatBotIds(HermesContext ctx) =>
    ctx.cache.get('chat.botIds', const Duration(seconds: 30), () async {
      final r = await ctx.socket.callMap('profiles.list', {
        'include_sessions': false,
      });
      return [
        for (final p in (r['profiles'] as List?) ?? const [])
          if (p is Map && p['name'] is String)
            p['is_default'] == true ? defaultBotId : p['name']! as String,
      ];
    }, now: ctx.now);

/// The bot of the call's `{id}`, or 404 `bot_not_found`.
Future<String> requireChatBot(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  if ((await chatBotIds(ctx)).contains(bot)) return bot;
  ctx.cache.remove('chat.botIds');
  if ((await chatBotIds(ctx)).contains(bot)) return bot;
  throw const HermesProblem(404, 'bot_not_found');
}

Map<String, Object?> jsonMap(Object? o) =>
    o is Map ? o.cast<String, Object?>() : const <String, Object?>{};

List<Map<String, Object?>> jsonMaps(Object? o) => [
  if (o is List)
    for (final e in o)
      if (e is Map) e.cast<String, Object?>(),
];

String? nonEmpty(Object? s) =>
    s is String && s.trim().isNotEmpty ? s.trim() : null;

/// A Hermes time (seconds since the epoch, or ISO text) as ISO text.
String? isoOf(Object? v) => switch (v) {
  final num n when n > 0 => DateTime.fromMillisecondsSinceEpoch(
    (n * 1000).round(),
    isUtc: true,
  ).toIso8601String(),
  final String s => DateTime.tryParse(s)?.toUtc().toIso8601String(),
  _ => null,
};

/// An `int` query parameter between [min] and [max], else [fallback].
int intQuery(
  HermesRequest req,
  String name,
  int fallback, {
  int min = 0,
  int max = 9007199254740991,
}) {
  final v = int.tryParse(req.queryParam(name) ?? '');
  if (v == null) return fallback;
  return v.clamp(min, max);
}
