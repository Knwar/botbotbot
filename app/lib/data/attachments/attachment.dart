import 'dart:convert';

/// What a message the user sends can carry besides text (spec §8 "chat").
///
/// Hermes's session chat takes images inline (`image_url` parts with a
/// `data:` URL) but no files: a file goes to the machine first
/// (`POST /bots/{id}/files`, Hermes's attachment staging) and the text names
/// its path as `@file:`, as the official app does.
abstract final class AttachmentKind {
  static const image = 'image';
  static const file = 'file';
}

/// One attachment of a message, as stored with it (`messages.attachments`,
/// `queued_messages.attachments` and the outbox payload, all JSON).
class ChatAttachment {
  const ChatAttachment({
    required this.kind,
    required this.name,
    this.mime,
    this.size,
    this.localPath,
    this.remotePath,
    this.url,
  });

  /// [AttachmentKind].
  final String kind;
  final String name;
  final String? mime;
  final int? size;

  /// The copy on this phone (app storage): what is sent and shown.
  final String? localPath;

  /// Where the file is on the machine once uploaded (files only).
  final String? remotePath;

  /// An image Hermes's transcript names by URL (`https:`), not stored here.
  final String? url;

  bool get isImage => kind == AttachmentKind.image;

  ChatAttachment copyWith({String? remotePath, String? localPath}) =>
      ChatAttachment(
        kind: kind,
        name: name,
        mime: mime,
        size: size,
        localPath: localPath ?? this.localPath,
        remotePath: remotePath ?? this.remotePath,
        url: url,
      );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'name': name,
    'mime': ?mime,
    'size': ?size,
    'localPath': ?localPath,
    'remotePath': ?remotePath,
    'url': ?url,
  };

  static ChatAttachment? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = json['kind'];
    final name = json['name'];
    if (kind is! String || name is! String) return null;
    String? s(Object? v) => v is String && v.isNotEmpty ? v : null;
    return ChatAttachment(
      kind: kind,
      name: name,
      mime: s(json['mime']),
      size: json['size'] is int ? json['size'] as int : null,
      localPath: s(json['localPath']),
      remotePath: s(json['remotePath']),
      url: s(json['url']),
    );
  }

  /// A list from its stored JSON (a string, or the decoded list); empty when
  /// there is none or it cannot be read.
  static List<ChatAttachment> decodeList(Object? stored) {
    Object? raw = stored;
    if (raw is String) {
      if (raw.isEmpty) return const [];
      try {
        raw = jsonDecode(raw);
      } on FormatException {
        return const [];
      }
    }
    if (raw is! List) return const [];
    return [for (final a in raw) ?fromJson(a)];
  }

  /// The stored form: null when there are none.
  static String? encodeList(List<ChatAttachment> list) =>
      list.isEmpty ? null : jsonEncode([for (final a in list) a.toJson()]);

  @override
  bool operator ==(Object other) =>
      other is ChatAttachment &&
      other.kind == kind &&
      other.name == name &&
      other.mime == mime &&
      other.size == size &&
      other.localPath == localPath &&
      other.remotePath == remotePath &&
      other.url == url;

  @override
  int get hashCode =>
      Object.hash(kind, name, mime, size, localPath, remotePath, url);

  @override
  String toString() => 'ChatAttachment(${jsonEncode(toJson())})';
}

/// How much a message may carry. Hermes takes a chat request of at most
/// 10 MB (`MAX_REQUEST_BYTES`), images inline as base64 (4/3 of their
/// size), and files of at most 16 MiB (its attachment cap).
abstract final class AttachmentLimits {
  static const maxPerMessage = 6;

  /// One image, after it was made smaller.
  static const imageBytes = 4 * 1024 * 1024;

  /// Every image of one message together (base64 and the text fit in 10 MB).
  static const imagesTotalBytes = 7 * 1024 * 1024;

  static const fileBytes = 16 * 1024 * 1024;

  /// The longest side a photo is sent with.
  static const imageMaxSide = 2048;
  static const imageQuality = 85;
}

/// Image types Hermes sends to the model as they are.
const inlineImageTypes = {'image/jpeg', 'image/png', 'image/gif', 'image/webp'};

/// The type of a file from its name.
String mimeOf(String name) {
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  return switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    'heic' || 'heif' => 'image/heic',
    'bmp' => 'image/bmp',
    'pdf' => 'application/pdf',
    'txt' || 'log' => 'text/plain',
    'md' => 'text/markdown',
    'csv' => 'text/csv',
    'json' => 'application/json',
    'zip' => 'application/zip',
    'mp3' => 'audio/mpeg',
    'm4a' => 'audio/mp4',
    'wav' => 'audio/wav',
    'mp4' => 'video/mp4',
    _ => 'application/octet-stream',
  };
}

// -- How attachments travel in the message text ------------------------------

/// The line naming one uploaded file in the text Hermes gets: the official
/// app's `@file:` reference, quoted with backticks.
String fileReference(String remotePath) => 'Attached: @file:`$remotePath`';

final _fileRef = RegExp(r'^Attached: @file:`([^`]+)`$');

/// The text Hermes gets for [text] with [files] (uploaded) named after it.
String textWithFiles(String text, List<ChatAttachment> files) {
  final refs = [
    for (final f in files)
      if (f.remotePath != null) fileReference(f.remotePath!),
  ];
  if (refs.isEmpty) return text;
  return [
    if (text.trim().isNotEmpty) '${text.trimRight()}\n',
    ...refs,
  ].join('\n');
}

/// The user's text and the files a message's text names ([textWithFiles]
/// reversed): the references are the text's last lines.
({String text, List<String> paths}) splitFileReferences(String text) {
  final lines = text.split('\n');
  final paths = <String>[];
  var end = lines.length;
  while (end > 0) {
    final line = lines[end - 1].trim();
    final m = _fileRef.firstMatch(line);
    if (m == null) break;
    paths.insert(0, m.group(1)!);
    end--;
  }
  if (paths.isEmpty) return (text: text, paths: const []);
  return (text: lines.take(end).join('\n').trimRight(), paths: paths);
}

/// A file's name from its path on the machine, without the prefix Hermes's
/// staging adds (`web-<hex>-`).
String nameFromMachinePath(String path) {
  final base = path.split('/').where((s) => s.isNotEmpty).lastOrNull ?? path;
  return base.replaceFirst(RegExp(r'^web-[0-9a-f]{8,}-'), '');
}
