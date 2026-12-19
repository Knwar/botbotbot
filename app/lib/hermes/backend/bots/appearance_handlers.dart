import 'dart:convert';

import '../../hermes_errors.dart';
import '../handlers/bots_handler.dart';
import '../hermes_backend.dart';
import 'bot_meta.dart';
import 'hermes_json.dart';

/// How bots look (A14), kept on Hermes so every phone shows the same:
///
/// - the picture is the profile's avatar (`profiles.set_asset`; Hermes takes
///   up to 2 MB);
/// - the background, the side chats' own backgrounds and the picture's seed
///   are ours, in `ui_meta.botbotbot` (`profiles.configure`);
/// - photos uploaded for a background (or a picture, until it is set) are
///   files in the bot's folder, `<bot home>/botbotbot/images/<id>.<ext>`
///   (`/api/files/upload`, read back with `/api/files/read`).
///
/// An image's id is the first 32 hex digits of its SHA-256, so the same
/// photo keeps its id as an upload and as the avatar.
const appearanceHandlers = <String, HermesHandler>{
  'GET /bots/{id}/appearance': getBotAppearance,
  'PUT /bots/{id}/appearance': putBotAppearance,
  'PUT /bots/{id}/appearance/chats/{sid}': putChatBackground,
  'DELETE /bots/{id}/appearance/chats/{sid}': deleteChatBackground,
  'POST /bots/{id}/images': uploadBotImage,
  'GET /bots/{id}/images/{imageId}': getBotImage,
};

/// Largest photo accepted; the app sends 512 px pictures and ~1600 px
/// backgrounds.
const imageMaxBytes = 4 * 1024 * 1024;

/// Hermes's own limit for a profile avatar.
const avatarMaxBytes = 2000000;

/// Photos uploaded but not used yet, per bot.
const imageMaxWaiting = 16;

/// An uploaded photo nothing names after this long is deleted.
const imageOrphanAge = Duration(hours: 1);

const _types = {'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp'};

/// The image type its first bytes show; null when it is not JPEG, PNG or
/// WebP.
String? sniffImage(List<int> b) {
  if (b.length >= 3 && b[0] == 0xff && b[1] == 0xd8 && b[2] == 0xff) {
    return 'image/jpeg';
  }
  const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (b.length >= 8 &&
      [for (var i = 0; i < 8; i++) b[i]].join() == png.join()) {
    return 'image/png';
  }
  if (b.length >= 12 &&
      ascii.decode(b.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
      ascii.decode(b.sublist(8, 12), allowInvalid: true) == 'WEBP') {
    return 'image/webp';
  }
  return null;
}

typedef _Stored = ({String id, String path, String name, DateTime? at});

Future<String> _imagesDir(HermesContext ctx, String bot) async =>
    '${await botHome(ctx, bot)}/botbotbot/images';

/// The photos stored for [bot], by image id.
Future<Map<String, _Stored>> _stored(HermesContext ctx, String dir) async {
  final Object? r;
  try {
    r = await ctx.rest.get('/api/files', query: {'path': dir});
  } on HermesHttpError catch (e) {
    if (e.status == 404) return {};
    rethrow;
  }
  final out = <String, _Stored>{};
  for (final e in jMaps(jMap(r)['entries'])) {
    final name = jStr(e['name']) ?? '';
    final path = jStr(e['path']);
    final m = RegExp(r'^([0-9a-f]{32})\.(jpg|png|webp)$').firstMatch(name);
    if (m == null || path == null || e['is_directory'] == true) continue;
    final mtime = jNum(e['mtime']);
    out[m[1]!] = (
      id: m[1]!,
      path: path,
      name: name,
      at: mtime == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch((mtime * 1000).round()),
    );
  }
  return out;
}

Future<List<int>> _readFile(HermesContext ctx, String path) async {
  final r = jMap(await ctx.rest.get('/api/files/read', query: {'path': path}));
  final data = jStr(r['data_url']) ?? '';
  final comma = data.indexOf(',');
  if (comma < 0) throw const HermesProblem(404, 'image_not_found');
  return base64.decode(data.substring(comma + 1));
}

Future<void> _deleteFile(HermesContext ctx, String path) async {
  try {
    await ctx.rest.delete('/api/files', body: {'path': path});
  } on HermesHttpError catch (e) {
    if (e.status != 404) rethrow;
  }
}

/// The photo ids [meta] names (the background and side chats' backgrounds;
/// the picture lives as the avatar, not here).
Set<String> _named(Map<String, Object?> meta) => {
  ?jStr(jMap(meta['background'])['imageId']),
  for (final c in jMaps(meta['chats'])) ?jStr(jMap(c['background'])['imageId']),
};

/// Deletes the photos nothing names: at once those [before] named, the
/// others once older than [imageOrphanAge] (an upload never used).
Future<void> _collect(
  HermesContext ctx,
  String dir,
  Map<String, Object?> after, {
  Map<String, Object?>? before,
}) async {
  final used = _named(after);
  final released = before == null ? const <String>{} : _named(before);
  final cutoff = ctx.now().subtract(imageOrphanAge);
  for (final s in (await _stored(ctx, dir)).values) {
    if (used.contains(s.id)) continue;
    if (released.contains(s.id) || (s.at != null && s.at!.isBefore(cutoff))) {
      await _deleteFile(ctx, s.path);
    }
  }
}

/// A `ChatBackground` from the app: only its kind's fields, defaults for
/// `dim` and `blur`.
Map<String, Object?> _clean(Object? raw) {
  final b = jMap(raw);
  switch (b['kind']) {
    case 'preset':
      final preset = jStr(b['preset']);
      if (preset == null || !RegExp(r'^[a-z0-9-]{1,32}$').hasMatch(preset)) {
        throw const HermesProblem(
          400,
          'validation_failed',
          'a preset background needs `preset`',
        );
      }
      return {'kind': 'preset', 'preset': preset};
    case 'photo':
      final image = jStr(b['imageId']);
      if (image == null || !RegExp(r'^[0-9a-f]{32}$').hasMatch(image)) {
        throw const HermesProblem(
          400,
          'validation_failed',
          'a photo background needs `imageId`',
        );
      }
      num unit(Object? v, num max, num fallback) =>
          v is num && v >= 0 && v <= max ? v : fallback;
      return {
        'kind': 'photo',
        'imageId': image,
        'dim': unit(b['dim'], 0.9, 0.3),
        'blur': unit(b['blur'], 1, 0),
      };
    default:
      return {'kind': 'none'};
  }
}

void _requireImages(Map<String, _Stored> stored, Iterable<String?> ids) {
  for (final id in ids) {
    if (id != null && !stored.containsKey(id)) {
      throw const HermesProblem(
        400,
        'image_not_found',
        'no such image for this bot',
      );
    }
  }
}

Future<HermesResponse> _appearance(HermesContext ctx, String bot) async =>
    HermesResponse.json((await readBot(ctx, bot))['appearance']);

/// `GET /bots/{id}/appearance`.
Future<HermesResponse> getBotAppearance(HermesContext ctx, HermesRequest req) =>
    _appearance(ctx, req.param('id'));

/// `PUT /bots/{id}/appearance`: the picture (set as the profile avatar, or
/// cleared back to the generated one) and/or the background.
Future<HermesResponse> putBotAppearance(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final b = req.jsonBody;
  final dir = await _imagesDir(ctx, bot);
  final stored = await _stored(ctx, dir);
  final avatar = b['avatar'] is Map ? jMap(b['avatar']) : null;
  final background = b.containsKey('background')
      ? _clean(b['background'])
      : null;
  _requireImages(stored, [jStr(background?['imageId'])]);
  String? seed;
  if (avatar != null) {
    seed = jText(avatar['seed']);
    if (seed == null || seed.length > 64) {
      throw const HermesProblem(
        400,
        'validation_failed',
        'the picture needs a `seed`',
      );
    }
    if (avatar['kind'] == 'photo') {
      final id = jStr(avatar['imageId']);
      if (id == null) {
        throw const HermesProblem(
          400,
          'validation_failed',
          'a photo picture needs `imageId`',
        );
      }
      final current = await botAvatar(ctx, bot, fresh: true);
      if (current?.imageId != id) {
        _requireImages(stored, [id]);
        final file = stored[id]!;
        final bytes = await _readFile(ctx, file.path);
        if (bytes.length > avatarMaxBytes) {
          throw const HermesProblem(
            413,
            'image_too_large',
            'A picture over 2 MB is not accepted',
          );
        }
        final mime = sniffImage(bytes) ?? 'image/png';
        await asBot(
          () => ctx.socket.callMap('profiles.set_asset', {
            'name': bot,
            'asset': 'avatar',
            'data': 'data:$mime;base64,${base64.encode(bytes)}',
          }),
        );
        forgetAvatar(ctx, bot);
        // It lives as the avatar now; a background using the same photo
        // keeps the file.
      }
    } else {
      await asBot(
        () => ctx.socket.callMap('profiles.set_asset', {
          'name': bot,
          'asset': 'avatar',
          'clear': true,
        }),
      );
      forgetAvatar(ctx, bot);
    }
  }
  Map<String, Object?>? before;
  final after = await updateUiMeta(ctx, bot, (m) {
    before = {...m};
    if (seed != null) m['avatarSeed'] = seed;
    if (background != null) m['background'] = background;
  });
  // The picture's upload, once it is the avatar, goes too.
  final avatarId = avatar?['kind'] == 'photo' ? jStr(avatar!['imageId']) : null;
  if (avatarId != null &&
      stored.containsKey(avatarId) &&
      !_named(after).contains(avatarId)) {
    await _deleteFile(ctx, stored[avatarId]!.path);
  }
  await _collect(ctx, dir, after, before: before);
  return _appearance(ctx, bot);
}

/// `PUT /bots/{id}/appearance/chats/{sid}`: a side chat's own background.
Future<HermesResponse> putChatBackground(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final sid = req.param('sid');
  final background = _clean(req.body);
  final dir = await _imagesDir(ctx, bot);
  _requireImages(await _stored(ctx, dir), [jStr(background['imageId'])]);
  Map<String, Object?>? before;
  final after = await updateUiMeta(ctx, bot, (m) {
    before = {...m};
    m['chats'] = [
      for (final c in jMaps(m['chats']))
        if (c['sessionId'] != sid) c,
      {'sessionId': sid, 'background': background},
    ];
  });
  await _collect(ctx, dir, after, before: before);
  return _appearance(ctx, bot);
}

/// `DELETE /bots/{id}/appearance/chats/{sid}`: back to the bot's background.
Future<HermesResponse> deleteChatBackground(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final sid = req.param('sid');
  final dir = await _imagesDir(ctx, bot);
  Map<String, Object?>? before;
  final after = await updateUiMeta(ctx, bot, (m) {
    before = {...m};
    m['chats'] = [
      for (final c in jMaps(m['chats']))
        if (c['sessionId'] != sid) c,
    ];
  });
  await _collect(ctx, dir, after, before: before);
  return _appearance(ctx, bot);
}

/// `POST /bots/{id}/images`: stores a photo in the bot's folder on Hermes.
Future<HermesResponse> uploadBotImage(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = req.param('id');
  final bytes = req.bodyBytes;
  if (bytes.length > imageMaxBytes) {
    throw const HermesProblem(
      413,
      'image_too_large',
      'Images over 4 MB are not accepted',
    );
  }
  final type = sniffImage(bytes);
  if (type == null) {
    throw const HermesProblem(
      415,
      'image_type',
      'Send a JPEG, PNG or WebP image',
    );
  }
  final dir = await _imagesDir(ctx, bot);
  final meta = botMetaOf(await profileRow(ctx, bot));
  await _collect(ctx, dir, meta);
  final stored = await _stored(ctx, dir);
  final used = _named(meta);
  final id = imageIdOf(bytes);
  final waiting = stored.keys.where((k) => !used.contains(k) && k != id).length;
  if (waiting >= imageMaxWaiting) {
    throw const HermesProblem(
      409,
      'too_many_images',
      'Too many photos are waiting to be used; try again later',
    );
  }
  if (!stored.containsKey(id)) {
    await ctx.rest.post(
      '/api/files/upload',
      body: {
        'path': '$dir/$id.${_types[type]}',
        'data_url': 'data:$type;base64,${base64.encode(bytes)}',
        'overwrite': true,
      },
    );
  }
  return HermesResponse.json({
    'id': id,
    'type': type,
    'size': bytes.length,
  }, status: 201);
}

/// `GET /bots/{id}/images/{imageId}`: the bot's picture (its avatar) or a
/// stored photo.
Future<HermesResponse> getBotImage(HermesContext ctx, HermesRequest req) async {
  final bot = req.param('id');
  final imageId = req.param('imageId');
  var avatar = await botAvatar(ctx, bot);
  if (avatar?.imageId != imageId) {
    avatar = await botAvatar(ctx, bot, fresh: true);
  }
  if (avatar != null && avatar.imageId == imageId) {
    return HermesResponse.bytes(avatar.bytes, contentType: avatar.mime);
  }
  if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(imageId)) {
    throw const HermesProblem(404, 'image_not_found');
  }
  final file = (await _stored(ctx, await _imagesDir(ctx, bot)))[imageId];
  if (file == null) throw const HermesProblem(404, 'image_not_found');
  final bytes = await _readFile(ctx, file.path);
  return HermesResponse.bytes(
    bytes,
    contentType: sniffImage(bytes) ?? 'application/octet-stream',
  );
}
