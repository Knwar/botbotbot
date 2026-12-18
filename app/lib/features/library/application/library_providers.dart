import 'dart:typed_data';

import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/remote/management.dart';

/// Which files the Library shows: one bot or all (null), and how far back
/// (null: any time).
typedef LibraryQuery = ({String? botId, int? days});

/// The files and images the bots made or received (`GET /library`), newest
/// first.
final libraryProvider = FutureProvider.autoDispose
    .family<List<api.LibraryItem>, LibraryQuery>(
      (ref, q) => manage(
        () => ref
            .watch(apiClientProvider)
            .listLibrary(
              bot: q.botId,
              since: q.days == null
                  ? null
                  : DateTime.now()
                        .toUtc()
                        .subtract(Duration(days: q.days!))
                        .toIso8601String(),
              limit: 500,
            ),
      ),
    );

/// A library file's bytes (`GET /bots/{id}/media`), by bot and path.
final libraryFileProvider = FutureProvider.autoDispose
    .family<Uint8List, (String, String)>((ref, key) async {
      final bytes = await manage(
        () =>
            ref.watch(apiClientProvider).getBotMedia(id: key.$1, path: key.$2),
      );
      return bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    });

/// Hands a file to the phone's share sheet: another app opens it, sends it
/// or saves it. Tests replace it.
final shareFileProvider =
    Provider<
      Future<void> Function(Uint8List bytes, String name, String mimeType)
    >(
      (ref) =>
          (bytes, name, mimeType) => SharePlus.instance.share(
            ShareParams(
              files: [XFile.fromData(bytes, name: name, mimeType: mimeType)],
              fileNameOverrides: [name],
            ),
          ),
    );

/// The Library's type filter.
enum LibraryFilter { all, images, documents, media, other }

/// Whether [item] passes [filter].
bool libraryMatches(
  api.LibraryItem item,
  LibraryFilter filter,
) => switch (filter) {
  LibraryFilter.all => true,
  LibraryFilter.images => item.kind == api.LibraryKind.image,
  LibraryFilter.documents => item.kind == api.LibraryKind.document,
  LibraryFilter.media =>
    item.kind == api.LibraryKind.audio || item.kind == api.LibraryKind.video,
  LibraryFilter.other =>
    item.kind == api.LibraryKind.archive || item.kind == api.LibraryKind.other,
};

/// How a file's content shows in the app: a picture, text (markdown or
/// plain), or nothing (open it in another app).
enum LibraryPreview { image, markdown, text, none }

LibraryPreview libraryPreviewOf(api.LibraryItem item) {
  if (item.tooLarge) return LibraryPreview.none;
  final name = item.name.toLowerCase();
  if (item.kind == api.LibraryKind.image && !name.endsWith('.svg')) {
    return LibraryPreview.image;
  }
  if (name.endsWith('.md') || name.endsWith('.markdown')) {
    return LibraryPreview.markdown;
  }
  final mime = item.mimeType;
  if (mime.startsWith('text/') ||
      mime == 'application/json' ||
      const [
        '.txt',
        '.csv',
        '.tsv',
        '.json',
        '.log',
        '.yaml',
        '.yml',
        '.xml',
      ].any(name.endsWith)) {
    return LibraryPreview.text;
  }
  return LibraryPreview.none;
}
