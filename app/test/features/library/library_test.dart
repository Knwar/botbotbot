import 'dart:convert';
import 'dart:typed_data';

import 'package:botbotbot/features/library/application/library_providers.dart';
import 'package:botbotbot/features/library/presentation/library_screen.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart';

final _png = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  ),
);

Map<String, Object?> item(
  String path, {
  String bot = 'default',
  String kind = 'document',
  String mime = 'text/plain',
  int size = 2048,
  String? session,
  String? title,
  bool tooLarge = false,
  String origin = 'reply',
}) => {
  'botId': bot,
  'path': path,
  'name': path.split('/').last,
  'kind': kind,
  'mimeType': mime,
  'size': size,
  'modifiedAt': '2026-12-17T10:00:00Z',
  'at': '2026-12-17T10:00:00Z',
  'sessionId': session,
  'sessionTitle': title,
  'origin': origin,
  'tooLarge': tooLarge,
};

ResponseBody bytes(List<int> b, String type) => ResponseBody.fromBytes(
  b,
  200,
  headers: {
    Headers.contentTypeHeader: [type],
  },
);

api.LibraryItem libItem(Map<String, Object?> j) => api.LibraryItem.fromJson(j);

Future<void> pill(WidgetTester tester, String name) async {
  final f = find.byKey(ValueKey('library-filter-$name'));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

void main() {
  late FakeCompanion companion;
  late List<Map<String, Object?>> files;
  late List<(int, String, String)> shared;

  setUp(() {
    shared = [];
    files = [
      item(
        '/opt/data/cache/images/cat.png',
        kind: 'image',
        mime: 'image/png',
        session: 's1',
        title: 'Draw a cat',
      ),
      item(
        '/opt/data/profiles/scout/cache/documents/notes.txt',
        bot: 'scout',
        session: 's2',
        title: 'Research notes',
      ),
      item(
        '/opt/data/cache/documents/report.pdf',
        mime: 'application/pdf',
        size: 3 * 1024 * 1024,
        origin: 'folder',
      ),
      item(
        '/opt/data/cache/audio/memo.ogg',
        kind: 'audio',
        mime: 'audio/ogg',
        tooLarge: true,
        size: 30 * 1024 * 1024,
      ),
    ];
    companion = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /library': (_) => files,
      'GET /bots/default/media': (o) => bytes(_png, 'image/png'),
      'GET /bots/scout/media': (o) =>
          bytes(utf8.encode('First finding.\nSecond finding.'), 'text/plain'),
      'DELETE /bots/scout/library': (o) => noContent(),
    });
  });

  Future<void> pump(WidgetTester tester, {String? botId}) => pumpControl(
    tester,
    LibraryScreen(botId: botId),
    companion: companion,
    overrides: [
      shareFileProvider.overrideWithValue(
        (b, name, mime) async => shared.add((b.length, name, mime)),
      ),
    ],
  );

  testWidgets('images in a grid, files in a list, with their bot', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('1 IMAGE'), findsOneWidget);
    expect(find.text('3 FILES'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('library-item-/opt/data/cache/images/cat.png')),
      findsOneWidget,
    );
    expect(find.text('notes.txt'), findsOneWidget);
    expect(find.text('report.pdf'), findsOneWidget);
    expect(find.textContaining('Scout'), findsWidgets);
    expect(find.textContaining('3.0 MB'), findsOneWidget);
    final asked = companion.callsTo('GET /library').single;
    expect(asked.query['limit'], 500);
    expect(asked.query.containsKey('bot'), isFalse);
    expect(asked.query.containsKey('since'), isFalse);
  });

  testWidgets('filters by type, date and bot', (tester) async {
    await pump(tester);

    await pill(tester, 'images');
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsNothing);
    expect(
      find.byKey(const ValueKey('library-item-/opt/data/cache/images/cat.png')),
      findsOneWidget,
    );

    await pill(tester, 'media');
    await tester.pumpAndSettle();
    expect(find.text('memo.ogg'), findsOneWidget);
    expect(find.text('report.pdf'), findsNothing);

    await pill(tester, 'other');
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('library-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days').last);
    await tester.pumpAndSettle();
    final since = DateTime.parse(
      companion.callsTo('GET /library').last.query['since'] as String,
    );
    expect(
      DateTime.now().difference(since).inHours,
      inInclusiveRange(7 * 24 - 1, 7 * 24 + 1),
    );

    await tester.tap(find.byKey(const ValueKey('bot-scout')));
    await tester.pumpAndSettle();
    expect(companion.callsTo('GET /library').last.query['bot'], 'scout');
  });

  testWidgets('a text file previews, shares, copies its path and opens '
      'its chat', (tester) async {
    await pump(tester);

    await tester.tap(find.text('notes.txt'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('library-text')), findsOneWidget);
    expect(find.textContaining('Second finding.'), findsOneWidget);
    expect(find.text('Research notes'), findsOneWidget);
    expect(find.text('Scout'), findsOneWidget);
    expect(
      companion.callsTo('GET /bots/scout/media').last.query['path'],
      '/opt/data/profiles/scout/cache/documents/notes.txt',
    );

    await tester.tap(find.byKey(const ValueKey('library-share')));
    await tester.pumpAndSettle();
    expect(shared, [(30, 'notes.txt', 'text/plain')]);

    await tester.tap(find.byKey(const ValueKey('library-open-chat')));
    await tester.pumpAndSettle();
    expect(find.text('route:/bots/scout?session=s2'), findsOneWidget);
  });

  testWidgets('an image opens zoomable', (tester) async {
    await pump(tester);

    await tester.tap(
      find.byKey(const ValueKey('library-item-/opt/data/cache/images/cat.png')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('library-image')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('a PDF opens in another app; a file too big has no share', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('report.pdf'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No preview'), findsOneWidget);
    expect(find.text('The bot’s files'), findsOneWidget);
    expect(find.byKey(const ValueKey('library-open-chat')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('library-open-in')));
    await tester.pumpAndSettle();
    expect(shared.single.$2, 'report.pdf');
    expect(shared.single.$3, 'application/pdf');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('memo.ogg'));
    await tester.pumpAndSettle();
    expect(find.textContaining('too big to preview'), findsOneWidget);
    expect(find.byKey(const ValueKey('library-share')), findsNothing);
    expect(find.byKey(const ValueKey('library-open-in')), findsNothing);
  });

  testWidgets('delete asks first, then reloads the list', (tester) async {
    await pump(tester);

    await tester.tap(find.text('notes.txt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('library-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete notes.txt?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    files.removeAt(1);
    await tester.pumpAndSettle();

    final sent = companion.callsTo('DELETE /bots/scout/library').single;
    expect(
      sent.query['path'],
      '/opt/data/profiles/scout/cache/documents/notes.txt',
    );
    expect(find.text('File deleted'), findsOneWidget);
    expect(find.text('notes.txt'), findsNothing);
    expect(companion.callsTo('GET /library'), hasLength(2));
  });

  testWidgets('a refused delete says why and stays', (tester) async {
    companion.routes['DELETE /bots/scout/library'] = (_) =>
        problem(403, 'forbidden', detail: 'Hermes keeps that file.');
    await pump(tester);

    await tester.tap(find.text('notes.txt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('library-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Hermes keeps that file.'), findsOneWidget);
    expect(find.byKey(const ValueKey('library-text')), findsOneWidget);
  });

  testWidgets('an empty library says what shows up here', (tester) async {
    files = [];
    await pump(tester, botId: 'scout');

    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(companion.callsTo('GET /library').single.query['bot'], 'scout');
  });

  group('logic', () {
    test('type filters', () {
      final img = libItem(item('/a.png', kind: 'image', mime: 'image/png'));
      final zip = libItem(item('/a.zip', kind: 'archive', mime: 'x'));
      final vid = libItem(item('/a.mp4', kind: 'video', mime: 'video/mp4'));
      expect(libraryMatches(img, LibraryFilter.images), isTrue);
      expect(libraryMatches(img, LibraryFilter.documents), isFalse);
      expect(libraryMatches(zip, LibraryFilter.other), isTrue);
      expect(libraryMatches(vid, LibraryFilter.media), isTrue);
      expect(libraryMatches(vid, LibraryFilter.all), isTrue);
    });

    test('previews', () {
      LibraryPreview of(
        String path,
        String kind,
        String mime, {
        bool big = false,
      }) => libraryPreviewOf(
        libItem(item(path, kind: kind, mime: mime, tooLarge: big)),
      );
      expect(of('/a.png', 'image', 'image/png'), LibraryPreview.image);
      expect(of('/a.svg', 'image', 'image/svg+xml'), LibraryPreview.none);
      expect(of('/a.md', 'document', 'text/markdown'), LibraryPreview.markdown);
      expect(of('/a.csv', 'document', 'text/csv'), LibraryPreview.text);
      expect(of('/a.json', 'other', 'application/json'), LibraryPreview.text);
      expect(of('/a.pdf', 'document', 'application/pdf'), LibraryPreview.none);
      expect(
        of('/a.png', 'image', 'image/png', big: true),
        LibraryPreview.none,
      );
    });
  });
}
