import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../db/open.dart' show botPicturesDirectory;
import 'local_notifier.dart' show notificationIdFor;

/// Finds the PNG of a bot's picture by bot id; null when there is none.
typedef BotPictureLookup = Future<String?> Function(String botId);

/// Each bot's picture as a small PNG on disk, for notifications.
///
/// The app writes them whenever it has the bot list ([sync]); notification
/// code, which may run in a background isolate with no database, looks one
/// up by bot id ([pathFor]). An index file next to the PNGs maps bot ids to
/// file names; it holds nothing else (no secrets, no names).
class BotPictureCache {
  BotPictureCache(this.dir);

  /// Where the PNGs and the index live.
  final Directory dir;

  static const _indexName = 'index.json';

  /// The cache in the app's support directory.
  static Future<BotPictureCache> open() async =>
      BotPictureCache(await botPicturesDirectory());

  /// [botId]'s picture, or null when there is none (never throws: a
  /// notification shows without a picture rather than not at all).
  static Future<String?> lookup(String botId) async {
    try {
      return (await open()).pathFor(botId);
    } on Object {
      return null;
    }
  }

  File get _index => File('${dir.path}/$_indexName');

  Map<String, String> _readIndex() {
    try {
      final json = jsonDecode(_index.readAsStringSync());
      if (json is! Map) return {};
      return {
        for (final e in json.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      };
    } on Object {
      return {};
    }
  }

  void _writeIndex(Map<String, String> index) {
    final tmp = File('${_index.path}.tmp');
    tmp.writeAsStringSync(jsonEncode(index), flush: true);
    tmp.renameSync(_index.path);
  }

  /// The PNG of [botId]'s picture, or null when none is cached.
  String? pathFor(String botId) {
    final name = _readIndex()[botId];
    if (name == null || name.contains('/')) return null;
    final f = File('${dir.path}/$name');
    return f.existsSync() ? f.path : null;
  }

  /// The file name for [botId]'s picture of look [key].
  static String fileName(String botId, String key) =>
      '${notificationIdFor(botId).toRadixString(16)}-$key.png';

  /// Brings the cache in line with [wanted] (bot id → a key that changes
  /// whenever the bot's look does): draws each picture that is missing or
  /// out of date with [render], and deletes pictures of bots no longer
  /// there or of looks no longer theirs. A picture [render] cannot draw
  /// (null, or it throws) is left out. Returns the bot ids drawn.
  Future<List<String>> sync(
    Map<String, String> wanted,
    Future<Uint8List?> Function(String botId) render,
  ) async {
    dir.createSync(recursive: true);
    final before = _readIndex();
    final index = <String, String>{};
    final drawn = <String>[];
    for (final MapEntry(key: botId, value: key) in wanted.entries) {
      final name = fileName(botId, key);
      if (before[botId] == name && File('${dir.path}/$name').existsSync()) {
        index[botId] = name;
        continue;
      }
      Uint8List? png;
      try {
        png = await render(botId);
      } on Object {
        png = null;
      }
      if (png == null) continue;
      final tmp = File('${dir.path}/$name.tmp');
      await tmp.writeAsBytes(png, flush: true);
      await tmp.rename('${dir.path}/$name');
      index[botId] = name;
      drawn.add(botId);
    }
    _writeIndex(index);
    final keep = {...index.values, _indexName};
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (!keep.contains(name)) {
        try {
          f.deleteSync();
        } on FileSystemException {
          // Gone already.
        }
      }
    }
    return drawn;
  }
}
