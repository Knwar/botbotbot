import 'package:botbotbot/features/capabilities/presentation/capabilities_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/support/fake_adapter.dart';
import 'control_support.dart';

Map<String, Object?> skill(String name, List<String> on, {String? d}) => {
  'name': name,
  'description': d ?? '$name skill',
  'category': null,
  'provenance': null,
  'enabledFor': on,
  'installedFor': ['default', 'scout'],
};

Map<String, Object?> plugin(String name, List<String> on) => {
  'name': name,
  'description': '$name plugin',
  'version': '1.0',
  'source': null,
  'enabledFor': on,
  'needsAuth': false,
};

Map<String, Object?> mcp(String name, List<String> on) => {
  'name': name,
  'transport': 'stdio',
  'description': '$name server',
  'enabledFor': on,
  'installedFor': ['default', 'scout'],
  'tools': 3,
};

FakeCompanion companion({
  List<Map<String, Object?>>? skills,
  Map<String, Answer> more = const {},
}) {
  var skillList =
      skills ??
      [
        skill('web-search', ['default', 'scout']),
        skill('github', ['default'], d: 'Issues and pull requests'),
      ];
  return FakeCompanion({
    'GET /bots': (_) => bots,
    'GET /skills': (_) => skillList,
    'PUT /skills/github': (o) {
      skillList = [
        skill('web-search', ['default', 'scout']),
        skill('github', ['default', 'scout'], d: 'Issues and pull requests'),
      ];
      return noContent();
    },
    'GET /plugins': (_) => [
      plugin('honcho', ['default']),
    ],
    'PUT /plugins/honcho': (_) => {'restartRequired': true},
    'GET /mcp-servers': (_) => [
      mcp('filesystem', ['default', 'scout']),
    ],
    'POST /mcp-servers/filesystem/test': (_) => {
      'ok': true,
      'error': null,
      'tools': ['read_file', 'write_file', 'list_dir'],
    },
    ...more,
  });
}

void main() {
  testWidgets('lists skills, says which bots have one, and searches', (
    tester,
  ) async {
    await pumpControl(
      tester,
      const CapabilitiesScreen(),
      companion: companion(),
    );

    expect(find.text('web-search'), findsOneWidget);
    expect(find.text('github'), findsOneWidget);
    expect(find.text('Off for some · on for Hermes'), findsOneWidget);
    expect(switchOn(tester, 'web-search'), isTrue);
    expect(switchOn(tester, 'github'), isFalse);

    await tester.enterText(find.byType(TextField), 'pull');
    await tester.pumpAndSettle();
    expect(find.text('web-search'), findsNothing);
    expect(find.text('github'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nothing-like-it');
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches'), findsOneWidget);
  });

  testWidgets('turns a skill on for one bot', (tester) async {
    final c = companion();
    await pumpControl(tester, const CapabilitiesScreen(), companion: c);

    await tester.tap(find.byKey(const ValueKey('bot-scout')));
    await tester.pumpAndSettle();
    expect(switchOn(tester, 'github'), isFalse);
    await tester.tap(dsSwitch('github'));
    await tester.pumpAndSettle();

    expect(c.callsTo('PUT /skills/github').single.body, {
      'enabled': true,
      'bots': ['scout'],
    });
    expect(switchOn(tester, 'github'), isTrue);
  });

  testWidgets('a plugin change asks for a gateway restart', (tester) async {
    final c = companion(
      more: {
        'POST /machine/gateway/restart': (_) =>
            jsonBody(202, {'accepted': true}),
      },
    );
    await pumpControl(tester, const CapabilitiesScreen(), companion: c);

    await tester.tap(find.text('Plugins'));
    await tester.pumpAndSettle();
    expect(find.text('honcho'), findsOneWidget);
    await tester.tap(dsSwitch('honcho'));
    await tester.pumpAndSettle();

    // All bots: the toggle goes to every bot.
    expect(c.callsTo('PUT /plugins/honcho').single.body, {'enabled': true});
    expect(
      find.text('Restart the gateway to apply the change.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Restart'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restart').last);
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /machine/gateway/restart'), hasLength(1));
    expect(find.text('Restart the gateway to apply the change.'), findsNothing);
  });

  testWidgets('tests an MCP server and shows its tools', (tester) async {
    final c = companion();
    await pumpControl(tester, const CapabilitiesScreen(), companion: c);

    await tester.tap(find.text('MCP servers'));
    await tester.pumpAndSettle();
    expect(find.text('filesystem'), findsOneWidget);
    await tester.tap(find.text('Test'));
    await tester.pumpAndSettle();

    expect(find.text('Connected · 3 tools'), findsOneWidget);
    expect(find.text('read_file\nwrite_file\nlist_dir'), findsOneWidget);
    expect(c.callsTo('POST /mcp-servers/filesystem/test'), hasLength(1));
  });

  testWidgets('installs a skill from the hub for the selected bot', (
    tester,
  ) async {
    final c = companion(
      more: {
        'GET /skills-hub': (_) => [
          {
            'name': 'arxiv',
            'description': 'Papers',
            'identifier': 'hub/arxiv',
            'source': 'hub',
            'trustLevel': 'verified',
            'tags': <String>[],
          },
        ],
        'POST /skills-hub/install': (_) => jsonBody(202, {
          'started': ['scout'],
        }),
      },
    );
    await pumpControl(tester, const CapabilitiesScreen(), companion: c);

    await tester.tap(find.byKey(const ValueKey('bot-scout')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse the skills hub'));
    await tester.pumpAndSettle();
    expect(find.text('Skills hub'), findsOneWidget);
    expect(find.text('arxiv'), findsOneWidget);

    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /skills-hub/install').single.body, {
      'identifier': 'hub/arxiv',
      'bots': ['scout'],
    });
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('no skills, and a failed load, each say so', (tester) async {
    final c = companion(
      skills: const [],
      more: {'GET /plugins': (_) => problem(500, 'internal')},
    );
    await pumpControl(tester, const CapabilitiesScreen(), companion: c);
    expect(find.text('No skills on this machine'), findsOneWidget);

    await tester.tap(find.text('Plugins'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });
}
