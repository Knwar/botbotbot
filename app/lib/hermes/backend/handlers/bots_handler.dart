import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';

/// The key under each profile's `ui_meta` (Hermes `profile.yaml`) where the
/// app keeps its own per-bot settings, written with `profiles.configure`:
///
/// ```json
/// {"color": "#7FB2F0", "role": "Research analyst", "hidden": false,
///  "avatarSeed": "scout", "background": {"kind": "none"}, "chats": []}
/// ```
///
/// `background` and `chats` follow the contract's `ChatBackground` and
/// `ChatBackgroundOverride`. The bot's name is Hermes's own `display_name`;
/// its picture is Hermes's profile avatar (`profiles.set_asset`).
const uiMetaKey = 'botbotbot';

/// The app's bot swatches; `default` takes the first (as the companion did).
const botColors = ['#E6D04A', '#7FB2F0', '#F0A04B', '#B79CF2', '#6FCF8E'];

/// How long a fetched bot picture is reused before it is read again.
const avatarMaxAge = Duration(minutes: 5);

/// A stable colour per bot id, so a bot keeps its colour on every phone.
String defaultBotColor(String botId) {
  if (botId == defaultBotId) return botColors.first;
  final d = crypto.sha256.convert(utf8.encode(botId)).bytes;
  final n = (d[0] << 24 | d[1] << 16 | d[2] << 8 | d[3]) & 0xffffffff;
  return botColors[1 + n % (botColors.length - 1)];
}

/// `release-scout` → `Release Scout`; the main bot is `Hermes`.
String defaultBotName(String botId) {
  if (botId == defaultBotId) return 'Hermes';
  final words = botId.split(RegExp(r'[-_]+')).where((w) => w.isNotEmpty);
  final name = words.map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
  return name.isEmpty ? botId : name;
}

/// The bots: Hermes's profiles (`profiles.list` on `/api/ws`, which carries
/// `ui_meta` and `has_avatar`; the REST list leaves our `ui_meta` out).
/// Each row is the contract's `Bot`. `default` first, then by id.
Future<List<Map<String, Object?>>> readBots(HermesContext ctx) async {
  final r = await ctx.socket.callMap('profiles.list', {
    'include_sessions': false,
  });
  final rows = [
    for (final p in (r['profiles'] as List?) ?? const [])
      if (p is Map && p['name'] is String) p.cast<String, Object?>(),
  ];
  final bots = await Future.wait(rows.map((p) => botJson(ctx, p)));
  return bots..sort((a, b) {
    final x = a['id']! as String;
    final y = b['id']! as String;
    if (x == defaultBotId) return -1;
    if (y == defaultBotId) return 1;
    return x.compareTo(y);
  });
}

/// One bot (the contract's `Bot`), or 404 `bot_not_found`.
Future<Map<String, Object?>> readBot(HermesContext ctx, String bot) async {
  final r = await ctx.socket.callMap('profiles.list', {
    'include_sessions': false,
  });
  for (final p in (r['profiles'] as List?) ?? const []) {
    if (p is! Map || p['name'] is! String) continue;
    final id = p['is_default'] == true ? defaultBotId : p['name'] as String;
    if (id == bot) return botJson(ctx, p.cast<String, Object?>());
  }
  throw const HermesProblem(404, 'bot_not_found');
}

/// Forgets the kept picture of [bot] (after it changed).
void forgetAvatar(HermesContext ctx, String bot) =>
    ctx.cache.remove('avatar.$bot');

/// `GET /bots`: hidden bots only with `includeHidden=true`.
Future<HermesResponse> listBots(HermesContext ctx, HermesRequest req) async {
  final all = req.queryParam('includeHidden') == 'true';
  return HermesResponse.json([
    for (final b in await readBots(ctx))
      if (all || b['hidden'] != true) b,
  ]);
}

/// The contract's `Bot` for one profile row of `profiles.list`.
///
/// The name: our own (`displayName` in [uiMetaKey]), else Hermes's
/// `display_name`, else the desktop app's bot title (`ui_meta.hermes-bots`),
/// else one made from the id.
Future<Map<String, Object?>> botJson(
  HermesContext ctx,
  Map<String, Object?> p,
) async {
  final id = p['is_default'] == true ? defaultBotId : p['name']! as String;
  final metaAll = p['ui_meta'];
  final meta = metaAll is Map && metaAll[uiMetaKey] is Map
      ? (metaAll[uiMetaKey] as Map).cast<String, Object?>()
      : const <String, Object?>{};
  final color = meta['color'];
  final role = meta['role'];
  final seed = meta['avatarSeed'];
  final avatar = p['has_avatar'] == true ? await botAvatar(ctx, id) : null;
  final title = metaAll is Map && metaAll['hermes-bots'] is Map
      ? (metaAll['hermes-bots'] as Map)['title']
      : null;
  final display = [meta['displayName'], p['display_name'], title]
      .whereType<String>()
      .map((s) => s.trim())
      .firstWhere((s) => s.isNotEmpty, orElse: () => '');
  final face = meta['avatar'];
  return {
    'id': id,
    'displayName': display.isNotEmpty ? display : defaultBotName(id),
    'color': color is String && RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(color)
        ? color
        : defaultBotColor(id),
    'avatar': face is String && face.isNotEmpty ? face : null,
    'profile': id,
    'role': role is String && role.trim().isNotEmpty ? role.trim() : null,
    'hidden': meta['hidden'] == true,
    'appearance': {
      'avatar': {
        'kind': avatar == null ? 'generated' : 'photo',
        'seed': seed is String && seed.isNotEmpty && seed.length <= 64
            ? seed
            : id,
        'imageId': avatar?.imageId,
      },
      'background': backgroundOf(meta['background']) ?? {'kind': 'none'},
      'chats': [
        for (final c
            in (meta['chats'] is List ? meta['chats']! as List : const []))
          if (c is Map &&
              c['sessionId'] is String &&
              backgroundOf(c['background']) != null)
            {
              'sessionId': c['sessionId'],
              'background': backgroundOf(c['background']),
            },
      ],
    },
  };
}

/// A `ChatBackground` the app can read, or null.
Map<String, Object?>? backgroundOf(Object? b) {
  if (b is! Map) return null;
  final kind = b['kind'];
  if (kind == 'none') return {'kind': 'none'};
  final preset = b['preset'];
  final image = b['imageId'];
  num? unit(Object? v, double max) => v is num && v >= 0 && v <= max ? v : null;
  if (kind == 'preset' &&
      preset is String &&
      RegExp(r'^[a-z0-9-]{1,32}$').hasMatch(preset)) {
    return {'kind': 'preset', 'preset': preset};
  }
  if (kind == 'photo' &&
      image is String &&
      RegExp(r'^[0-9a-f]{32}$').hasMatch(image)) {
    return {
      'kind': 'photo',
      'imageId': image,
      'dim': ?unit(b['dim'], 0.9),
      'blur': ?unit(b['blur'], 1),
    };
  }
  return null;
}

/// A stored picture: its id (the first 32 hex digits of its SHA-256), type
/// and bytes.
typedef BotPicture = ({String imageId, String mime, List<int> bytes});

/// The image id of [bytes].
String imageIdOf(List<int> bytes) =>
    crypto.sha256.convert(bytes).toString().substring(0, 32);

/// The bot's avatar from Hermes (`profiles.get_asset`), named by the first
/// 32 hex digits of its SHA-256 (so a new picture gets a new id and the
/// app's image cache stays right). Null when it has none.
Future<BotPicture?> botAvatar(
  HermesContext ctx,
  String bot, {
  bool fresh = false,
}) async {
  final key = 'avatar.$bot';
  if (fresh) ctx.cache.remove(key);
  return ctx.cache.get<BotPicture?>(key, avatarMaxAge, () async {
    final Map<String, Object?> r;
    try {
      r = await ctx.socket.callMap('profiles.get_asset', {
        'name': bot,
        'asset': 'avatar',
      });
    } on HermesRpcError {
      // An unknown profile.
      throw const HermesProblem(404, 'bot_not_found');
    }
    final data = r['data'];
    if (r['found'] != true || data is! String) return null;
    final m = RegExp(
      r'^data:([\w/+.-]+);base64,(.*)$',
      dotAll: true,
    ).firstMatch(data);
    if (m == null) return null;
    final bytes = base64.decode(m.group(2)!);
    return (imageId: imageIdOf(bytes), mime: m.group(1)!, bytes: bytes);
  }, now: ctx.now);
}
