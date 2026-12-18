import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha1;
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

import '../db/open.dart' show attachmentsDirectory;
import 'attachment.dart';

/// Why an attachment cannot go.
sealed class AttachmentProblem implements Exception {
  const AttachmentProblem();
}

/// Bigger than [limit] bytes even after it was made smaller.
final class AttachmentTooLarge extends AttachmentProblem {
  const AttachmentTooLarge(this.name, this.limit);
  final String name;
  final int limit;
}

/// The file could not be read (it went away, or no permission).
final class AttachmentUnreadable extends AttachmentProblem {
  const AttachmentUnreadable(this.name);
  final String name;
}

/// The attachments of messages, kept in the app's own storage: what the user
/// picked (photos made smaller), until it is sent and after, so the thread
/// can show it; and images read from Hermes's transcript.
class AttachmentFiles {
  AttachmentFiles(this._root, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  /// In the app support directory (not backed up as user documents).
  factory AttachmentFiles.appSupport() => AttachmentFiles(attachmentsDirectory);

  final Future<Directory> Function() _root;
  final Uuid _uuid;
  Directory? _dir;

  Future<Directory> _directory() async {
    final d = _dir ??= await _root();
    if (!d.existsSync()) await d.create(recursive: true);
    return d;
  }

  static String _safe(String name) {
    final s = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
    return s.isEmpty ? 'attachment' : s;
  }

  Future<File> _write(String name, List<int> bytes) async {
    final dir = await _directory();
    final f = File('${dir.path}/${_uuid.v4()}-${_safe(name)}');
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }

  /// Takes a picked file in: an image Hermes can read is made at most
  /// [AttachmentLimits.imageMaxSide] on its longest side (a JPEG, unless it
  /// is small already); anything else goes as a file. Throws
  /// [AttachmentProblem].
  Future<ChatAttachment> import(String path, {String? name}) async {
    final source = File(path);
    final fileName = name ?? source.uri.pathSegments.last;
    final int size;
    try {
      size = await source.length();
    } on FileSystemException {
      throw AttachmentUnreadable(fileName);
    }
    final mime = mimeOf(fileName);
    if (inlineImageTypes.contains(mime)) {
      final Uint8List bytes;
      try {
        bytes = await source.readAsBytes();
      } on FileSystemException {
        throw AttachmentUnreadable(fileName);
      }
      final prepared = await prepareImage(bytes, mime);
      if (prepared != null) {
        if (prepared.bytes.length > AttachmentLimits.imageBytes) {
          throw AttachmentTooLarge(fileName, AttachmentLimits.imageBytes);
        }
        final outName = prepared.mime == mime
            ? fileName
            : '${_stem(fileName)}.jpg';
        final f = await _write(outName, prepared.bytes);
        return ChatAttachment(
          kind: AttachmentKind.image,
          name: outName,
          mime: prepared.mime,
          size: prepared.bytes.length,
          localPath: f.path,
        );
      }
      // Not decodable: it goes as a file.
    }
    if (size > AttachmentLimits.fileBytes) {
      throw AttachmentTooLarge(fileName, AttachmentLimits.fileBytes);
    }
    final dir = await _directory();
    final File copy;
    try {
      copy = await source.copy('${dir.path}/${_uuid.v4()}-${_safe(fileName)}');
    } on FileSystemException {
      throw AttachmentUnreadable(fileName);
    }
    return ChatAttachment(
      kind: AttachmentKind.file,
      name: fileName,
      mime: mime,
      size: size,
      localPath: copy.path,
    );
  }

  static String _stem(String name) {
    final i = name.lastIndexOf('.');
    return i > 0 ? name.substring(0, i) : name;
  }

  /// Stores an image Hermes's transcript holds as a `data:` URL, once per
  /// content (the same image read twice is one file). Null when it is not
  /// one.
  Future<ChatAttachment?> saveDataImage(String dataUrl, {int index = 0}) async {
    final m = RegExp(
      r'^data:(image/[A-Za-z0-9.+-]+)(?:;[^,]*)?;base64,(.*)$',
      dotAll: true,
    ).firstMatch(dataUrl);
    if (m == null) return null;
    final Uint8List bytes;
    try {
      bytes = base64Decode(m.group(2)!.replaceAll(RegExp(r'\s'), ''));
    } on FormatException {
      return null;
    }
    final mime = m.group(1)!;
    final ext = switch (mime) {
      'image/png' => 'png',
      'image/gif' => 'gif',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final hash = sha1.convert(bytes).toString().substring(0, 16);
    final dir = await _directory();
    final f = File('${dir.path}/h-$hash.$ext');
    if (!f.existsSync()) await f.writeAsBytes(bytes, flush: true);
    return ChatAttachment(
      kind: AttachmentKind.image,
      name: 'image-${index + 1}.$ext',
      mime: mime,
      size: bytes.length,
      localPath: f.path,
    );
  }

  /// The bytes of [a]'s copy here. Throws [AttachmentUnreadable].
  Future<Uint8List> read(ChatAttachment a) async {
    final path = a.localPath;
    if (path == null) throw AttachmentUnreadable(a.name);
    try {
      return await File(path).readAsBytes();
    } on FileSystemException {
      throw AttachmentUnreadable(a.name);
    }
  }

  /// Removes [a]'s copy (an attachment taken off before sending).
  Future<void> discard(ChatAttachment a) async {
    final path = a.localPath;
    if (path == null) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

/// [bytes] as they will be sent: images over [AttachmentLimits.imageMaxSide]
/// or over 1.5 MB are scaled down and saved as JPEG (orientation applied);
/// smaller ones go as they are, and so do GIFs (they may move). Null when
/// [bytes] is not an image this can read. Runs off the UI isolate.
Future<({Uint8List bytes, String mime})?> prepareImage(
  Uint8List bytes,
  String mime,
) async {
  if (mime == 'image/gif') return (bytes: bytes, mime: mime);
  return Isolate.run(() => _prepare(bytes, mime));
}

({Uint8List bytes, String mime})? _prepare(Uint8List bytes, String mime) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  const maxSide = AttachmentLimits.imageMaxSide;
  final longest = decoded.width > decoded.height
      ? decoded.width
      : decoded.height;
  final rotated = decoded.exif.imageIfd.orientation;
  if (longest <= maxSide &&
      bytes.length <= 1536 * 1024 &&
      (rotated == null || rotated == 1)) {
    return (bytes: bytes, mime: mime);
  }
  var image = img.bakeOrientation(decoded);
  if (longest > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  var quality = AttachmentLimits.imageQuality;
  var out = img.encodeJpg(image, quality: quality);
  while (out.length > AttachmentLimits.imageBytes && quality > 40) {
    quality -= 15;
    out = img.encodeJpg(image, quality: quality);
  }
  return (bytes: out, mime: 'image/jpeg');
}
