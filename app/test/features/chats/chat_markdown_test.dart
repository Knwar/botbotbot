import 'package:botbotbot/features/chat/presentation/chat_markdown.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import 'chats_test_support.dart';

void main() {
  group('parsing', () {
    test('MEDIA tags split a reply into text and files', () {
      final parts = chatParts(
        'Here it is:\nMEDIA:/opt/data/out/chart.png.\nAnd the notes.',
      );
      expect(parts.map((p) => p.mediaPath), [
        null,
        '/opt/data/out/chart.png',
        null,
      ]);
      expect(parts.first.markdown, contains('Here it is'));
      expect(chatParts('plain').single.markdown, 'plain');
    });

    test('Copy as text drops the markdown and keeps link targets', () {
      expect(
        markdownAsText(
          '## Plan\n**Ship** the _beta_ — see [notes](https://x.test/n).\n'
          '```sh\nmake ship\n```',
        ),
        'Plan\nShip the beta — see notes (https://x.test/n).\nmake ship',
      );
    });
  });

  late List<String> clipboard;
  late List<Uri> launched;

  setUp(() {
    clipboard = [];
    launched = [];
  });

  Future<FakeCompanion> pump(WidgetTester tester, Widget child) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final companion = FakeCompanion({
      'GET /bots/scout/media': (o) =>
          jsonBody(404, {'code': 'media_not_found', 'detail': 'not served'}),
    });
    await pumpChatsApp(
      tester,
      overrides: [
        companion.override,
        linkLauncherProvider.overrideWithValue(
          (uri) async => launched.add(uri),
        ),
      ],
      home: Scaffold(body: SelectionArea(child: child)),
    );
    return companion;
  }

  testWidgets('a web link opens outside the app; other schemes do not', (
    tester,
  ) async {
    await pump(
      tester,
      const Column(
        children: [
          ChatMarkdown('Read [the docs](https://x.test/docs)', botId: 'scout'),
          ChatMarkdown('Or [this file](file:///etc/passwd)', botId: 'scout'),
        ],
      ),
    );

    await tester.tapOnText(find.textRange.ofSubstring('the docs'));
    await settleScreen(tester);
    await tester.tapOnText(find.textRange.ofSubstring('this file'));
    await settleScreen(tester);

    expect(launched, [Uri.parse('https://x.test/docs')]);
  });

  testWidgets('a file the machine does not serve says so and copies its path', (
    tester,
  ) async {
    final companion = await pump(
      tester,
      const ChatMarkdown(
        'Saved it.\nMEDIA:/opt/data/out/chart.png',
        botId: 'scout',
      ),
    );

    expect(find.text('chart.png'), findsOneWidget);
    expect(find.text('Image'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('media-/opt/data/out/chart.png')),
    );
    await settleScreen(tester);

    final asked = companion.sent('GET /bots/scout/media').single;
    expect(asked.queryParameters['path'], '/opt/data/out/chart.png');
    expect(find.text('On the machine'), findsOneWidget);

    await tester.tap(find.byTooltip('Copy path'));
    await settleScreen(tester);
    expect(clipboard, ['/opt/data/out/chart.png']);
    expect(find.text('Path copied'), findsOneWidget);
  });

  testWidgets('a code block copies its code', (tester) async {
    await pump(
      tester,
      const ChatMarkdown('Run:\n\n```sh\nmake ship\n```', botId: 'scout'),
    );

    await tester.tap(find.byTooltip('Copy code'));
    await settleScreen(tester);
    expect(clipboard.single.trim(), 'make ship');
  });

  testWidgets('on a phone, a long press offers Copy and Copy as text', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pump(
      tester,
      const MessageMenu(
        text: 'The **beta** first.',
        markdown: true,
        child: ChatMarkdown('The **beta** first.', botId: 'scout'),
      ),
    );

    await tester.longPress(find.byType(ChatMarkdown));
    await settleScreen(tester);
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Copy as text'));
    await settleScreen(tester);
    expect(clipboard, ['The beta first.']);
    expect(find.text('Copied'), findsOneWidget);

    await tester.longPress(find.byType(ChatMarkdown));
    await settleScreen(tester);
    await tester.tap(find.text('Copy'));
    await settleScreen(tester);
    expect(clipboard.last, 'The **beta** first.');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('on desktop a long press is left to text selection', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pump(
      tester,
      const MessageMenu(
        text: 'Select me',
        child: ChatMarkdown('Select me', botId: 'scout'),
      ),
    );

    await tester.longPress(find.byType(ChatMarkdown));
    await settleScreen(tester);
    // No menu took the gesture.
    expect(find.text('Select text'), findsNothing);
    expect(find.byType(SelectionArea), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
