import 'package:botbotbot/features/chat/domain/thread.dart';
import 'package:botbotbot/features/chat/presentation/activity_row.dart';
import 'package:botbotbot/features/chat/presentation/code_highlight.dart';
import 'package:botbotbot/features/chat/presentation/tool_output.dart';
import 'package:botbotbot/l10n/gen/app_localizations.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('reading tool output', () {
    test('the summary is the command, path or query, else the preview', () {
      expect(
        toolSummary(
          const ToolItem('terminal', args: '{"command":"ls -la\\npwd"}'),
        ),
        'ls -la',
      );
      expect(
        toolSummary(
          const ToolItem('read_file', args: '{"limit":3,"path":"/a/b.py"}'),
        ),
        '/a/b.py',
      );
      expect(
        toolSummary(const ToolItem('x', args: '{"other":"first"}')),
        'first',
      );
      expect(toolSummary(const ToolItem('x', preview: 'hello')), 'hello');
      expect(toolSummary(const ToolItem('x')), isNull);
    });

    test('a terminal tool reads as terminal output', () {
      final o = toolOutputOf(
        const ToolItem('terminal', args: '{"command":"ls"}', output: 'a\nb'),
      );
      expect(o.kind, ToolOutputKind.terminal);
      expect(o.text, 'a\nb');
    });

    test('a JSON answer shows its main text field', () {
      final o = toolOutputOf(
        const ToolItem(
          'terminal',
          output: '{"output":"total 3","exit_code":0}',
        ),
      );
      expect(o.kind, ToolOutputKind.terminal);
      expect(o.text, 'total 3');
      final j = toolOutputOf(const ToolItem('x', output: '{"a":1}'));
      expect(j.kind, ToolOutputKind.code);
      expect(j.language, 'json');
      expect(j.text, contains('"a": 1'));
    });

    test('a diff is a diff; a file is code in its language', () {
      const diff = '--- a/x\n+++ b/x\n@@ -1 +1 @@\n-old\n+new';
      expect(looksLikeDiff(diff), isTrue);
      expect(looksLikeDiff('just text\n+ a list item'), isFalse);
      expect(
        toolOutputOf(const ToolItem('patch', output: diff)).kind,
        ToolOutputKind.diff,
      );
      final code = toolOutputOf(
        const ToolItem(
          'read_file',
          args: '{"path":"/srv/app.py"}',
          output: 'def f(): pass',
        ),
      );
      expect((code.kind, code.language), (ToolOutputKind.code, 'py'));
      expect(
        toolOutputOf(const ToolItem('web_search', output: 'results')).kind,
        ToolOutputKind.text,
      );
    });

    test('images are found as URLs and machine paths', () {
      final i = toolImagesOf(
        'Saved MEDIA:/opt/data/out/chart.png and see '
        'https://x.test/a.jpg?s=1 or "/tmp/b.webp". Not /tmp/c.txt',
      );
      expect(i.urls, ['https://x.test/a.jpg?s=1']);
      expect(i.paths, ['/opt/data/out/chart.png', '/tmp/b.webp']);
      expect(toolImagesOf(null).urls, isEmpty);
    });
  });

  group('ANSI', () {
    test('escapes are stripped', () {
      expect(
        stripAnsi('\x1B[1;31mred\x1B[0m plain\x1B[2K\x1B]0;title\x07'),
        'red plain',
      );
    });

    test('colour and bold runs are kept', () {
      final runs = ansiRuns('a\x1B[32mgreen\x1B[1m bold\x1B[0mz');
      expect(runs.map((r) => (r.text, r.color, r.bold)), [
        ('a', null, false),
        ('green', 2, false),
        (' bold', 2, true),
        ('z', null, false),
      ]);
    });
  });

  group('code highlighting', () {
    String kinds(String code, String? lang) => highlightCode(code, lang)
        .where((r) => r.$1 != CodeToken.plain)
        .map((r) => '${r.$1.name}:${r.$2}')
        .join(' ');

    test('keywords, strings, numbers and comments', () {
      expect(
        kinds('def f(x):\n  return "hi" # done\n', 'python'),
        'keyword:def keyword:return string:"hi" comment:# done',
      );
      expect(
        kinds('const n = 42; // why\nString s;', 'dart'),
        'keyword:const number:42 comment:// why type:String',
      );
      expect(kinds('{"a": true, "b": 1}', 'json'), contains('string:"a"'));
    });

    test('the runs rebuild the code exactly', () {
      const code = 'SELECT * FROM t WHERE id = 3; -- one\n';
      expect(highlightCode(code, 'sql').map((r) => r.$2).join(), code);
      expect(kinds(code, 'sql'), contains('keyword:SELECT'));
    });

    test('plain text is not highlighted', () {
      expect(kinds('if this is 3', 'text'), isEmpty);
    });

    test('a path names its language', () {
      expect(languageOfPath('/a/b.ts'), isNotNull);
      expect(languageOfPath('/a/b.yml'), 'yml');
      expect(kinds('a: true # x', 'yml'), contains('comment:# x'));
      expect(languageOfPath('/a/notes'), isNull);
    });
  });

  group('tool rows', () {
    Future<void> pumpRow(WidgetTester tester, List<ToolItem> tools) =>
        tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: DsTheme.light(),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ActivityRow(
                    activity: TurnActivity(tools),
                    live: false,
                    botId: 'b1',
                    initiallyOpen: true,
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('a row shows name, summary, duration and opens to details', (
      tester,
    ) async {
      await pumpRow(tester, [
        const ToolItem(
          'terminal',
          args: '{"command":"ls -la"}',
          output: '\x1B[32mREADME.md\x1B[0m',
          state: ToolState.done,
          duration: Duration(milliseconds: 2400),
        ),
        const ToolItem(
          'patch',
          output: '@@ -1 +1 @@\n-old\n+new',
          state: ToolState.failed,
        ),
      ]);
      expect(find.text('ls -la'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('tool-duration-terminal')))
            .data,
        '2.4s',
      );
      expect(find.textContaining('Failed'), findsOneWidget);
      expect(find.text('Output'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('tool-row-terminal')));
      await tester.pumpAndSettle();
      expect(find.text('Input'), findsOneWidget);
      expect(find.text('Output'), findsOneWidget);
      // ANSI colour codes are drawn, not printed.
      expect(find.textContaining('\x1B'), findsNothing);
      expect(
        find.textContaining('README.md', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('tool-row-patch')));
      await tester.pumpAndSettle();
      expect(find.textContaining('+new', findRichText: true), findsOneWidget);
    });

    testWidgets('long output folds behind Show all', (tester) async {
      final long = List.generate(60, (i) => 'line $i').join('\n');
      await pumpRow(tester, [
        ToolItem('web_search', output: long, state: ToolState.done),
      ]);
      await tester.tap(find.byKey(const ValueKey('tool-row-web_search')));
      await tester.pumpAndSettle();
      expect(find.textContaining('line 59'), findsNothing);
      await tester.tap(find.textContaining('more lines'));
      await tester.pumpAndSettle();
      expect(find.textContaining('line 59'), findsOneWidget);
    });
  });

  test('durations read short', () {
    expect(toolDurationLabel(const Duration(milliseconds: 300)), '0.3s');
    expect(toolDurationLabel(const Duration(seconds: 75)), '1m 15s');
  });
}
