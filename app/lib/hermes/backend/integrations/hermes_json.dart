import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';

/// Small readers for Hermes's JSON, which the app never trusts to have a
/// shape (the companion's `control/json.ts`), and the bot list the
/// management handlers share.
typedef Obj = Map<String, Object?>;

Obj obj(Object? x) =>
    x is Map ? x.cast<String, Object?>() : const <String, Object?>{};

List<Object?> arr(Object? x) => x is List ? x : const [];

String? str(Object? x) => x is String ? x : null;

/// A string that is not empty, or null.
String? text(Object? x) => x is String && x.isNotEmpty ? x : null;

num? numOf(Object? x) => x is num && x.isFinite ? x : null;

/// A whole number (the contract's integers must stay integers in JSON).
int? intOf(Object? x) => x is num && x.isFinite ? x.round() : null;

bool isTrue(Object? x) => x == true;

List<String> strings(Object? x) => [
  for (final s in arr(x))
    if (s is String) s,
];

/// Hermes times are ISO strings or epoch seconds; the contract's are ISO.
String? isoOf(Object? x) {
  if (x is num && x.isFinite) {
    return DateTime.fromMillisecondsSinceEpoch(
      (x * 1000).round(),
      isUtc: true,
    ).toIso8601String();
  }
  if (x is String && x.isNotEmpty) {
    return DateTime.tryParse(x)?.toUtc().toIso8601String();
  }
  return null;
}

int? msOf(Object? x) {
  final iso = isoOf(x);
  return iso == null ? null : DateTime.parse(iso).millisecondsSinceEpoch;
}

/// Hermes's words, cut short and without anything that looks like a key.
String? redact(String? s) {
  if (s == null) return null;
  final cut = s.replaceAllMapped(
    RegExp(r'(sk-|key-|Bearer\s+)[A-Za-z0-9._-]{6,}'),
    (m) => '${m.group(1)}…',
  );
  return cut.length > 500 ? cut.substring(0, 500) : cut;
}

/// A refusal of the request as given (the contract's `validation_failed`).
HermesProblem invalid(String detail) =>
    HermesProblem(400, 'validation_failed', detail);

final _capabilityName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:@/-]{0,199}$');

/// A skill, plugin or server name the app may pass on to Hermes.
void checkName(String name) {
  if (!_capabilityName.hasMatch(name)) throw invalid('not a valid name');
}

/// Whether Hermes answered [status] (a [HermesHttpError]).
bool isStatus(Object e, int status) =>
    e is HermesHttpError && e.status == status;

/// One bot as the dashboard lists it: its id (Hermes's profile name,
/// `default` for the main one) and its Hermes home.
typedef HermesBot = ({String id, String? home});

const _botsKey = 'integrations.bots';

/// Every bot (Hermes's profiles, `GET /api/profiles`), `default` first. Kept
/// a few seconds, so a cross-bot call asks once.
Future<List<HermesBot>> hermesBots(HermesContext ctx) =>
    ctx.cache.get(_botsKey, const Duration(seconds: 5), () async {
      final res = obj(await ctx.rest.get('/api/profiles'));
      final bots = <HermesBot>[
        for (final p in arr(res['profiles']).map(obj))
          if (str(p['name']) case final name?)
            (
              id: p['is_default'] == true ? defaultBotId : name,
              home: switch (str(p['path'])) {
                final h? when h.startsWith('/') => h.replaceAll(
                  RegExp(r'/+$'),
                  '',
                ),
                _ => null,
              },
            ),
      ];
      if (!bots.any((b) => b.id == defaultBotId)) {
        bots.insert(0, (id: defaultBotId, home: null));
      }
      bots.sort((a, b) {
        if (a.id == defaultBotId) return -1;
        if (b.id == defaultBotId) return 1;
        return a.id.compareTo(b.id);
      });
      return bots;
    }, now: ctx.now);

Future<List<String>> botIds(HermesContext ctx) async => [
  for (final b in await hermesBots(ctx)) b.id,
];

/// The bot, or 404 `bot_not_found`.
Future<HermesBot> requireBot(HermesContext ctx, String id) async {
  for (final b in await hermesBots(ctx)) {
    if (b.id == id) return b;
  }
  throw const HermesProblem(404, 'bot_not_found');
}

/// The bots a change goes to: those asked for (each must exist), or every
/// bot when none are named.
Future<List<String>> botsFor(HermesContext ctx, Object? asked) async {
  final all = await botIds(ctx);
  final wanted = strings(asked);
  if (wanted.isEmpty) return all;
  for (final b in wanted) {
    if (!all.contains(b)) throw const HermesProblem(404, 'bot_not_found');
  }
  return wanted;
}

/// A JSON body's string field, trimmed ('' when absent).
String field(Obj body, String key) => (str(body[key]) ?? '').trim();
