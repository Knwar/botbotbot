import 'package:botbotbot/features/config/presentation/config_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'control_support.dart';

const yaml =
    'model:\n  default: claude-sonnet\n'
    'api_key: <kept on the machine>\n';

Map<String, Object?> file(
  String bot,
  String text, {
  List<Map<String, Object?>> issues = const [],
}) => {'bot': bot, 'yaml': text, 'maskedSecrets': 1, 'issues': issues};

FakeCompanion companion({Map<String, Answer> more = const {}}) =>
    FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /machine': (_) => machineJson(),
      'GET /config-file': (o) => o.queryParameters['bot'] == 'scout'
          ? file('scout', 'model:\n  default: claude-haiku\n')
          : file(
              'default',
              yaml,
              issues: [
                {
                  'severity': 'warning',
                  'message': 'toolsets is empty',
                  'hint': null,
                },
              ],
            ),
      ...more,
    });

Finder get editor => find.byKey(const ValueKey('config-editor'));

void main() {
  testWidgets('shows the file, its problems and the notes', (tester) async {
    await pumpControl(tester, const ConfigScreen(), companion: companion());

    expect(find.text('on mac-mini'), findsOneWidget);
    expect(tester.widget<TextField>(editor).controller!.text, yaml);
    expect(find.text('1 PROBLEM'), findsOneWidget);
    expect(find.text('warning: toolsets is empty'), findsOneWidget);
    expect(
      find.textContaining('1 secret shows as <kept on the machine>'),
      findsOneWidget,
    );
    expect(find.textContaining('comments and formatting'), findsOneWidget);
    // Nothing to save yet.
    final save = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save'),
    );
    expect(save.onPressed, isNull);
  });

  testWidgets('saves the edited text, restarting when asked', (tester) async {
    final c = companion(
      more: {
        'PUT /config-file': (o) => {
          ...file('default', (o.data as Map)['yaml'] as String),
          'restarted': true,
        },
        'POST /machine/gateway/restart': (_) => {'accepted': true},
      },
    );
    await pumpControl(tester, const ConfigScreen(), companion: c);

    await tester.enterText(editor, '$yaml# more\n');
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsWidgets);

    await tester.ensureVisible(dsSwitch('Restart the gateway after saving'));
    await tester.pumpAndSettle();
    await tester.tap(dsSwitch('Restart the gateway after saving'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save and restart gateway'));
    await tester.pumpAndSettle();

    expect(c.callsTo('PUT /config-file').single.body, {
      'bot': 'default',
      'yaml': '$yaml# more\n',
      'restartGateway': true,
    });
    expect(find.text('Saved · gateway restarting'), findsOneWidget);
    expect(find.text('No problems found'), findsOneWidget);
    expect(find.text('Unsaved changes'), findsNothing);
  });

  testWidgets('invalid YAML shows why and keeps the edit', (tester) async {
    final c = companion(
      more: {
        'PUT /config-file': (_) =>
            problem(422, 'invalid_yaml', detail: 'line 2: bad indent'),
      },
    );
    await pumpControl(tester, const ConfigScreen(), companion: c);

    await tester.enterText(editor, 'model:\n default: [\n');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('NOT SAVED'), findsOneWidget);
    expect(
      find.text('The text is not valid YAML. line 2: bad indent'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(editor).controller!.text,
      'model:\n default: [\n',
    );
  });

  testWidgets('restores an earlier version into the editor', (tester) async {
    final c = companion(
      more: {
        'GET /config-file/revisions': (_) => [
          {'id': 7, 'savedAt': '2026-12-01T10:00:00Z', 'size': 42},
        ],
        'GET /config-file/revisions/7': (_) => {
          'id': 7,
          'bot': 'default',
          'yaml': 'model:\n  default: old-model\n',
          'savedAt': '2026-12-01T10:00:00Z',
        },
      },
    );
    await pumpControl(tester, const ConfigScreen(), companion: c);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('42 bytes'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('revision-7')));
    await tester.pumpAndSettle();
    expect(find.text('model:\n  default: old-model\n'), findsOneWidget);
    await tester.tap(find.text('Restore into the editor'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(editor).controller!.text,
      'model:\n  default: old-model\n',
    );
    expect(find.text('Unsaved changes'), findsWidgets);
    expect(c.callsTo('PUT /config-file'), isEmpty);
  });

  testWidgets('switching bots with unsaved edits asks first', (tester) async {
    await pumpControl(tester, const ConfigScreen(), companion: companion());

    await tester.enterText(editor, 'edited: true\n');
    await tester.pumpAndSettle();
    await tester.tap(find.text('scout'));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(editor).controller!.text, 'edited: true\n');

    await tester.tap(find.text('scout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(editor).controller!.text,
      'model:\n  default: claude-haiku\n',
    );
  });

  testWidgets('going back with unsaved edits asks first', (tester) async {
    await pumpControl(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => context.push('/config'),
            child: const Text('open'),
          ),
        ),
      ),
      companion: companion(),
      routes: [
        GoRoute(
          path: '/config',
          builder: (context, state) => const ConfigScreen(),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(editor, 'edited: true\n');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('a file that does not load offers a retry', (tester) async {
    final c = companion(
      more: {'GET /config-file': (_) => problem(500, 'internal')},
    );
    await pumpControl(tester, const ConfigScreen(), companion: c);
    expect(editor, findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });
}
