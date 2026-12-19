import 'dart:convert';

import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import '../integrations/hermes_json.dart';

/// The Library: files and images each bot made or received, in one place.
///
/// Hermes keeps no index of them. Like its desktop app, the app builds one
/// from each bot's latest chats (the `MEDIA:` files of replies and the paths
/// tools report), and adds the files in the bot's own media folders
/// (pictures and documents people sent, images the bot made, screenshots,
/// voice). Everything goes through Hermes's dashboard: the bot's home is the
/// `path` of its profile, folders are listed with `GET /api/files`, chats
/// read with `/api/sessions`, and files deleted with `DELETE /api/files`.
/// Only files inside the bot's home are listed (the main bot's home without
/// the other bots' profiles), without hidden folders or key files.

const libraryKinds = [
  'image',
  'document',
  'audio',
  'video',
  'archive',
  'other',
];

/// Hermes's media folders under a home (`gateway/platforms/base.py`, the
/// legacy names too).
const _mediaDirs = [
  'cache/images',
  'cache/documents',
  'cache/audio',
  'cache/videos',
  'cache/screenshots',
  'image_cache',
  'document_cache',
  'audio_cache',
  'video_cache',
  'browser_screenshots',
  'images',
  'screenshots',
  'downloads',
];
const _maxFilesPerDir = 500;
const _sessionsPerBot = 30;
const _messagesPerSession = 200;

/// At most this many folders are listed for files chats name outside the
/// media folders.
const _refFolders = 40;

/// Files above this size stay on the machine (the media call refuses them).
const mediaMaxBytes = 25 * 1024 * 1024;

const _kinds = <String, List<String>>{
  'image': [
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.webp',
    '.bmp',
    '.svg',
    '.heic',
    '.heif',
  ],
  'audio': ['.mp3', '.m4a', '.ogg', '.oga', '.opus', '.wav', '.flac', '.aac'],
  'video': ['.mp4', '.webm', '.mov', '.mkv', '.m4v'],
  'document': [
    '.pdf', '.txt', '.md', '.markdown', '.csv', '.tsv', '.json', '.html', //
    '.htm', '.xml', '.yaml', '.yml', '.log', '.rtf', '.doc', '.docx', '.odt',
    '.xls', '.xlsx', '.ods', '.ppt', '.pptx', '.odp', '.epub',
  ],
  'archive': ['.zip', '.tar', '.gz', '.tgz', '.bz2', '.xz', '.7z', '.rar'],
};

const _types = <String, String>{
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.bmp': 'image/bmp',
  '.svg': 'image/svg+xml',
  '.pdf': 'application/pdf',
  '.txt': 'text/plain; charset=utf-8',
  '.md': 'text/markdown; charset=utf-8',
  '.csv': 'text/csv; charset=utf-8',
  '.json': 'application/json',
  '.html': 'text/plain; charset=utf-8',
  '.mp3': 'audio/mpeg',
  '.m4a': 'audio/mp4',
  '.ogg': 'audio/ogg',
  '.wav': 'audio/wav',
  '.mp4': 'video/mp4',
  '.webm': 'video/webm',
  '.zip': 'application/zip',
};

/// Files that hold keys or private state: never listed.
final _secretName = RegExp(
  r'^(\.env.*|auth.*\.json|.*\.(pem|key|p12|db|db-wal|db-shm|sqlite3?)|'
  r'id_(rsa|ed25519|ecdsa).*|config\.ya?ml|.*\.token)$',
  caseSensitive: false,
);

String _basename(String path) => path.substring(path.lastIndexOf('/') + 1);

String _ext(String path) {
  final name = _basename(path);
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot).toLowerCase();
}

String kindOf(String path) {
  final ext = _ext(path);
  for (final MapEntry(:key, :value) in _kinds.entries) {
    if (value.contains(ext)) return key;
  }
  return 'other';
}

String mediaType(String path) =>
    _types[_ext(path)] ?? 'application/octet-stream';

/// A tool whose result names files it made (the desktop app's list, plus
/// screenshots).
final _producerTool = RegExp(
  r'(?:^|_)(?:creat(?:e|ion)|download|export|generat(?:e|ion)|render|save|'
  r'speech|tts|write|screenshot|vision)(?:_|$)',
  caseSensitive: false,
);
final _mediaTag = RegExp(r'''MEDIA:\s*[`"']?([^\s`"'<>]+)''');

typedef _Ref = ({String path, String sessionId, String? sessionTitle, int at});

typedef _Listed = ({String path, int size, int mtimeMs});

String _textOf(Object? content) {
  if (content is String) return content;
  if (content == null) return '';
  try {
    return jsonEncode(content);
  } on Object {
    return '';
  }
}

/// Paths a message names: `MEDIA:` tags anywhere; markdown links into the
/// home in replies; any home path a producing tool reports.
List<String> pathsIn(Obj message, String home) {
  final text = _textOf(message['content']);
  if (text.isEmpty) return const [];
  final out = <String>{};
  for (final m in _mediaTag.allMatches(text)) {
    out.add((m.group(1) ?? '').replaceAll(RegExp(r'[.,;:)\]]+$'), ''));
  }
  final home0 = RegExp.escape(home);
  final role = str(message['role']);
  if (role == 'assistant') {
    for (final m in RegExp('\\]\\(($home0/[^\\s)]+)\\)').allMatches(text)) {
      out.add(m.group(1) ?? '');
    }
  } else if (role == 'tool' &&
      _producerTool.hasMatch(
        str(message['tool_name']) ?? str(message['name']) ?? '',
      )) {
    final homePath = RegExp(
      '($home0/[^\\s"\'`<>)\\]\\\\]+\\.[A-Za-z0-9]{1,8})(?![A-Za-z0-9])',
    );
    for (final m in homePath.allMatches(text)) {
      out.add(m.group(1) ?? '');
    }
  }
  return [
    for (final p in out)
      if (p.startsWith('/')) p,
  ];
}

/// Whether [path] is inside the bot's home (the main bot's home leaves out
/// the other bots), and not hidden or a key file.
bool _inHome(String bot, String home, String path) {
  if (!path.startsWith('$home/')) return false;
  final rest = path.substring(home.length + 1);
  if (bot == defaultBotId && rest.startsWith('profiles/')) return false;
  final parts = rest.split('/');
  return !parts.any((p) => p.isEmpty || p == '..' || p.startsWith('.')) &&
      !_secretName.hasMatch(_basename(path));
}

/// One folder through Hermes's file listing: files and folders, with paths
/// spelled under [dir]. A folder Hermes does not have, or refuses, is empty.
Future<({List<_Listed> files, List<String> dirs})> _list(
  HermesContext ctx,
  String bot,
  String dir,
) async {
  final Obj res;
  try {
    res = obj(await ctx.rest.get('/api/files', bot: bot, query: {'path': dir}));
  } on HermesException {
    return (files: const <_Listed>[], dirs: const <String>[]);
  }
  final files = <_Listed>[];
  final dirs = <String>[];
  for (final e in arr(res['entries']).map(obj)) {
    final name = str(e['name']);
    if (name == null ||
        name.isEmpty ||
        name.contains('/') ||
        name.startsWith('.')) {
      continue;
    }
    final path = '$dir/$name';
    if (e['is_directory'] == true) {
      dirs.add(path);
    } else if (e['broken_link'] != true) {
      files.add((
        path: path,
        size: intOf(e['size']) ?? 0,
        mtimeMs: ((numOf(e['mtime']) ?? 0) * 1000).round(),
      ));
    }
  }
  return (files: files, dirs: dirs);
}

Future<void> _walk(
  HermesContext ctx,
  String bot,
  String dir,
  int depth,
  List<_Listed> out,
) async {
  if (out.length >= _maxFilesPerDir) return;
  final (:files, :dirs) = await _list(ctx, bot, dir);
  for (final f in files) {
    if (out.length >= _maxFilesPerDir) return;
    out.add(f);
  }
  if (depth > 0) {
    for (final sub in dirs) {
      await _walk(ctx, bot, sub, depth - 1, out);
    }
  }
}

/// Runs [fn] over [items], [n] at a time.
Future<void> _pool<T>(
  List<T> items,
  int n,
  Future<void> Function(T item) fn,
) async {
  var next = 0;
  await Future.wait([
    for (var w = 0; w < n && w < items.length; w++)
      () async {
        while (next < items.length) {
          await fn(items[next++]);
        }
      }(),
  ]);
}

typedef _Chat = ({String marker, List<_Ref> refs});

/// The files the bot's latest chats name. Each chat is read again only when
/// it changed (its last activity and message count), kept in the machine's
/// cache.
Future<List<_Ref>> _refs(HermesContext ctx, String bot, String home) async {
  List<Obj> sessions;
  try {
    sessions = [
      for (final s in arr(
        obj(
          await ctx.rest.get(
            '/api/sessions',
            bot: bot,
            query: {'limit': _sessionsPerBot, 'order': 'recent'},
          ),
        )['sessions'],
      ))
        obj(s),
    ];
  } on HermesException {
    sessions = const [];
  }
  final key = 'library.chats.$bot';
  final held = ctx.cache.peek<Map<String, _Chat>>(key) ?? const {};
  final kept = <String, _Chat>{};
  await _pool(sessions, 4, (s) async {
    final sid = str(s['id']);
    if (sid == null || (intOf(s['message_count']) ?? 1) == 0) return;
    final marker = '${s['last_active']}:${s['message_count']}';
    final old = held[sid];
    if (old != null && old.marker == marker) {
      kept[sid] = old;
      return;
    }
    try {
      final res = obj(
        await ctx.rest.get(
          '/api/sessions/${Uri.encodeComponent(sid)}/messages',
          bot: bot,
          query: {
            'order': 'latest',
            'limit': _messagesPerSession,
            'tool_preview_chars': 4000,
            'inline_images': false,
          },
        ),
      );
      final title = str(s['title']);
      final fallback = msOf(s['last_active']) ?? msOf(s['started_at']) ?? 0;
      kept[sid] = (
        marker: marker,
        refs: [
          for (final m in arr(res['messages']).map(obj))
            for (final path in pathsIn(m, home))
              (
                path: path,
                sessionId: sid,
                sessionTitle: title,
                at: msOf(m['timestamp']) ?? fallback,
              ),
        ],
      );
    } on HermesException {
      if (old != null) kept[sid] = old;
    }
  });
  ctx.cache.put(key, kept, now: ctx.now);
  return [for (final c in kept.values) ...c.refs];
}

Map<String, Object?> _item(String bot, String path, _Ref? ref, _Listed f) => {
  'botId': bot,
  'path': path,
  'name': _basename(path),
  'kind': kindOf(path),
  'mimeType': mediaType(path),
  'size': f.size,
  'modifiedAt': DateTime.fromMillisecondsSinceEpoch(
    f.mtimeMs,
    isUtc: true,
  ).toIso8601String(),
  'at': DateTime.fromMillisecondsSinceEpoch(
    ref?.at ?? f.mtimeMs,
    isUtc: true,
  ).toIso8601String(),
  'sessionId': ref?.sessionId,
  'sessionTitle': ref?.sessionTitle,
  'origin': ref == null ? 'folder' : 'reply',
  'tooLarge': f.size > mediaMaxBytes,
};

/// The bot's files: its media folders, and the files its chats name.
Future<List<Map<String, Object?>>> _botItems(
  HermesContext ctx,
  HermesBot b,
) async {
  final home = b.home;
  if (home == null) return const [];
  final listed = <String, _Listed>{};
  await _pool(_mediaDirs, 4, (dir) async {
    final files = <_Listed>[];
    await _walk(ctx, b.id, '$home/$dir', 2, files);
    for (final f in files) {
      if (_inHome(b.id, home, f.path)) listed[f.path] = f;
    }
  });
  final refs = <String, _Ref>{};
  final all = await _refs(ctx, b.id, home)
    ..sort((x, y) => y.at.compareTo(x.at));
  for (final r in all) {
    if (_inHome(b.id, home, r.path)) refs.putIfAbsent(r.path, () => r);
  }
  // Sizes of files the chats name outside the media folders: one listing
  // per folder.
  final folders = {
    for (final p in refs.keys)
      if (!listed.containsKey(p)) p.substring(0, p.lastIndexOf('/')),
  }.take(_refFolders).toList();
  await _pool(folders, 4, (dir) async {
    for (final f in (await _list(ctx, b.id, dir)).files) {
      if (refs.containsKey(f.path)) listed[f.path] = f;
    }
  });
  return [
    for (final MapEntry(key: path, value: ref) in refs.entries)
      if (listed[path] case final f?) _item(b.id, path, ref, f),
    for (final MapEntry(key: path, value: f) in listed.entries)
      if (!refs.containsKey(path)) _item(b.id, path, null, f),
  ];
}

/// `GET /library`: one bot's files (`?bot=`), or every bot's, newest first.
Future<HermesResponse> listLibrary(HermesContext ctx, HermesRequest req) async {
  final bot = req.queryParam('bot');
  final kind = req.queryParam('kind');
  final sinceRaw = req.queryParam('since');
  final limit = (int.tryParse(req.queryParam('limit') ?? '') ?? 200).clamp(
    1,
    500,
  );
  if (kind != null && !libraryKinds.contains(kind)) {
    throw invalid('unknown kind');
  }
  final since = sinceRaw == null ? null : DateTime.tryParse(sinceRaw);
  if (sinceRaw != null && since == null) {
    throw invalid('since must be a date-time');
  }
  final bots = bot == null
      ? await hermesBots(ctx)
      : [await requireBot(ctx, bot)];
  final all = [
    for (final items in await Future.wait(bots.map((b) => _botItems(ctx, b))))
      ...items,
  ];
  int at(Map<String, Object?> i) =>
      DateTime.parse(i['at']! as String).millisecondsSinceEpoch;
  final out =
      [
        for (final i in all)
          if ((kind == null || i['kind'] == kind) &&
              (since == null || at(i) >= since.millisecondsSinceEpoch))
            i,
      ]..sort((a, b) {
        final c = at(b) - at(a);
        return c != 0
            ? c
            : (a['path']! as String).compareTo(b['path']! as String);
      });
  return HermesResponse.json(out.take(limit).toList());
}

/// `DELETE /bots/{id}/library?path=`: deletes a library file through Hermes.
Future<HermesResponse> deleteLibraryFile(
  HermesContext ctx,
  HermesRequest req,
) async {
  final b = await requireBot(ctx, req.param('id'));
  final path = req.queryParam('path') ?? '';
  final home = b.home;
  if (home == null || !_inHome(b.id, home, path)) {
    throw const HermesProblem(
      404,
      'media_not_found',
      "This file is not in the bot's files",
    );
  }
  await ctx.rest.delete(
    '/api/files',
    bot: b.id,
    body: {'path': path, 'recursive': false},
  );
  return const HermesResponse.noContent();
}
