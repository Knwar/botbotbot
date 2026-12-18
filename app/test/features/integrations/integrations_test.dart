import 'package:botbotbot/features/capabilities/presentation/capabilities_screen.dart';
import 'package:botbotbot/features/integrations/application/integrations_providers.dart';
import 'package:botbotbot/features/integrations/presentation/add_mcp_server_screen.dart';
import 'package:botbotbot/features/integrations/presentation/integrations_screen.dart';
import 'package:botbotbot/features/integrations/presentation/mcp_sign_in.dart';
import 'package:botbotbot/features/integrations/presentation/memory_provider_screen.dart';
import 'package:botbotbot/features/integrations/presentation/memory_providers_screen.dart';
import 'package:botbotbot/features/integrations/presentation/model_routing_screen.dart';
import 'package:botbotbot/features/integrations/presentation/plugin_catalog_screen.dart';
import 'package:botbotbot/features/integrations/presentation/tools_screen.dart';
import 'package:botbotbot/features/integrations/presentation/toolset_screen.dart';
import 'package:botbotbot/features/messaging/presentation/telegram_setup_screen.dart'
    show openLinkProvider;
import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../control/control_support.dart';

Map<String, Object?> field(
  String key,
  String kind, {
  String? value,
  bool set = false,
  List<Map<String, String>> options = const [],
  List<Map<String, String>> when = const [],
}) => {
  'key': key,
  'label': key,
  'kind': kind,
  'description': '',
  'placeholder': '',
  'required': false,
  'set': set,
  'value': value,
  'url': null,
  'options': options,
  'showWhen': when,
  'minimum': null,
  'maximum': null,
};

Map<String, Object?> provider(
  String name, {
  bool active = false,
  String status = 'ready',
  List<Map<String, Object?>> keys = const [],
  String? postSetup,
}) => {
  'name': name,
  'badge': 'paid',
  'tag': '$name voices',
  'active': active,
  'status': status,
  'needsSubscription': false,
  'keys': keys,
  'postSetup': postSetup,
  'webCapabilities': <String>[],
};

Map<String, Object?> mcpServer(
  String name, {
  String auth = 'none',
  List<String>? exclude,
}) => {
  'name': name,
  'transport': 'http',
  'description': null,
  'enabledFor': ['default'],
  'installedFor': ['default'],
  'tools': 2,
  'url': 'https://$name.example/mcp',
  'auth': auth,
  'source': 'config',
  'toolsExclude': ?exclude,
};

/// Scrolls the screen's list until [f] is built and on screen.
Future<void> reveal(WidgetTester tester, Finder f) async {
  await tester.dragUntilVisible(
    f,
    find.byType(ListView).first,
    const Offset(0, -200),
  );
  await tester.pump();
}

void main() {
  group('logic', () {
    final fields = [
      for (final f in [
        field(
          'mode',
          'select',
          value: 'cloud',
          options: [
            {'value': 'cloud', 'label': 'cloud'},
            {'value': 'local', 'label': 'local'},
          ],
        ),
        field(
          'base_url',
          'text',
          when: [
            {'key': 'mode', 'value': 'local'},
          ],
        ),
        field('api_key', 'secret', set: true),
      ])
        api.MemoryField.fromJson(f),
    ];

    test('a memory field with conditions shows only when they hold', () {
      expect(visibleMemoryFields(fields, {'mode': 'cloud'}).map((f) => f.key), [
        'mode',
        'api_key',
      ]);
      expect(visibleMemoryFields(fields, {'mode': 'local'}).map((f) => f.key), [
        'mode',
        'base_url',
        'api_key',
      ]);
    });

    test('memory changes: edited and shown fields, a blank secret kept', () {
      expect(memoryChanges(fields, {'api_key': '', 'base_url': 'x'}), isEmpty);
      expect(memoryChanges(fields, {'mode': 'local', 'base_url': 'http://h'}), {
        'mode': 'local',
        'base_url': 'http://h',
      });
      expect(memoryChanges(fields, {'api_key': 'k'}), {'api_key': 'k'});
    });

    test('MCP tool filters: allowed and excluded', () {
      const all = ['a', 'b', 'c'];
      expect(mcpAllowed(all, exclude: ['b']), {'a', 'c'});
      expect(mcpAllowed(all, include: ['a']), {'a'});
      expect(mcpExcluded(all, {'a', 'c'}), ['b']);
      expect(mcpExcluded(all, {'a', 'b', 'c'}), isEmpty);
    });
  });

  testWidgets('Integrations lists each area and opens it', (tester) async {
    final c = FakeCompanion({
      'GET /mcp-servers': (_) => [mcpServer('linear')],
      'GET /plugins': (_) => <Object>[],
      'GET /skills': (_) => <Object>[],
    });
    await pumpControl(tester, const IntegrationsScreen(), companion: c);
    expect(find.text('Integrations'), findsOneWidget);
    expect(find.text('1 on'), findsOneWidget);
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(find.text('route:/settings/integrations/tools'), findsOneWidget);
  });

  testWidgets('Tools: switches a tool for the bot and opens its providers', (
    tester,
  ) async {
    var on = false;
    final c = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /bots/default/tools': (_) => [
        {
          'name': 'tts',
          'label': 'Text-to-Speech',
          'description': 'Speak',
          'enabled': on,
          'configured': false,
          'hasProviders': true,
        },
      ],
      'PUT /bots/default/tools/tts': (o) {
        on = true;
        return {'enabled': true, 'postSetupStarted': null};
      },
    });
    await pumpControl(tester, const ToolsScreen(), companion: c);
    expect(find.text('Speak · Needs setup'), findsOneWidget);
    await tester.tap(dsSwitch('Text-to-Speech'));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /bots/default/tools/tts').single.body, {
      'enabled': true,
    });
    expect(switchOn(tester, 'Text-to-Speech'), isTrue);
    await tester.tap(find.text('Text-to-Speech'));
    await tester.pumpAndSettle();
    expect(
      find.text('route:/settings/integrations/tools/tts?bot=default'),
      findsOneWidget,
    );
  });

  testWidgets('a tool: chooses a provider and saves its key, masked', (
    tester,
  ) async {
    var active = 'Edge';
    final c = FakeCompanion({
      'GET /bots/scout/tools/tts': (_) => {
        'name': 'tts',
        'label': 'Text-to-Speech',
        'description': 'Speak',
        'activeProvider': active,
        'providers': [
          provider('Edge', active: active == 'Edge'),
          provider(
            'ElevenLabs',
            active: active == 'ElevenLabs',
            status: 'needs_keys',
            keys: [
              {
                'key': 'ELEVENLABS_API_KEY',
                'label': 'ElevenLabs key',
                'url': null,
                'set': false,
              },
            ],
          ),
          provider('Piper', status: 'needs_setup', postSetup: 'piper'),
        ],
        'searchBackend': null,
        'extractBackend': null,
      },
      'PUT /bots/scout/tools/tts/provider': (o) {
        active = 'ElevenLabs';
        return {'provider': 'ElevenLabs', 'needsSubscription': false};
      },
      'PUT /bots/scout/tools/tts/keys': (_) => {
        'set': {'ELEVENLABS_API_KEY': true},
      },
      'GET /bots/scout/tools': (_) => <Object>[],
    });
    await pumpControl(
      tester,
      const ToolsetScreen(botId: 'scout', toolset: 'tts'),
      companion: c,
    );
    expect(find.text('Needs a key'), findsOneWidget);
    await tester.tap(dsSwitch('Apply to every bot'));
    await tester.pump();
    await tester.tap(find.text('ElevenLabs'));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /bots/scout/tools/tts/provider').single.body, {
      'provider': 'ElevenLabs',
      'allBots': true,
    });
    await tester.enterText(
      find.byKey(const ValueKey('key-ELEVENLABS_API_KEY')),
      'el-secret',
    );
    await tester.pump();
    await reveal(tester, find.byKey(const ValueKey('save-keys')));
    await tester.tap(find.byKey(const ValueKey('save-keys')));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /bots/scout/tools/tts/keys').single.body, {
      'values': {'ELEVENLABS_API_KEY': 'el-secret'},
      'allBots': true,
    });
    expect(find.text('el-secret'), findsNothing);
  });

  testWidgets('a tool: runs its provider\'s install with its progress', (
    tester,
  ) async {
    var running = true;
    final c = FakeCompanion({});
    c.routes['GET /bots/scout/tools/tts'] = (_) => {
      'name': 'tts',
      'label': 'Text-to-Speech',
      'description': 'Speak',
      'activeProvider': 'Piper',
      'providers': [
        provider(
          'Piper',
          active: true,
          status: 'needs_setup',
          postSetup: 'piper',
        ),
      ],
      'searchBackend': null,
      'extractBackend': null,
    };
    c.routes['POST /bots/scout/tools/tts/setup'] = (_) => {
      'running': true,
      'exitCode': null,
      'lines': <String>[],
    };
    c.routes['GET /bots/scout/tools/tts/setup'] = (_) => {
      'running': running,
      'exitCode': running ? null : 0,
      'lines': ['Downloading voice'],
    };
    await pumpControl(
      tester,
      const ToolsetScreen(botId: 'scout', toolset: 'tts'),
      companion: c,
    );
    await reveal(tester, find.byKey(const ValueKey('run-setup')));
    await tester.tap(find.byKey(const ValueKey('run-setup')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(c.callsTo('POST /bots/scout/tools/tts/setup').single.body, {
      'key': 'piper',
    });
    running = false;
    await tester.pump(ToolsetScreen.pollEvery);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Downloading voice'), findsOneWidget);
    expect(find.text('Installed.'), findsOneWidget);
  });

  testWidgets('memory providers: says each one\'s state and picks built-in', (
    tester,
  ) async {
    var active = 'honcho';
    final c = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /bots/default/memory-providers': (_) => {
        'active': active,
        'providers': [
          {
            'name': 'honcho',
            'description': 'Honcho memory',
            'status': 'ready',
            'configured': true,
            'dependenciesInstalled': true,
            'hasSetupSteps': true,
            'requiredEnv': <String>[],
          },
          {
            'name': 'mem0',
            'description': 'Mem0',
            'status': 'unavailable',
            'configured': false,
            'dependenciesInstalled': false,
            'hasSetupSteps': true,
            'requiredEnv': <String>[],
          },
        ],
      },
      'PUT /bots/default/memory-provider': (o) {
        active = '';
        return {'active': '', 'restartRequired': true};
      },
    });
    await pumpControl(tester, const MemoryProvidersScreen(), companion: c);
    expect(find.text('In use'), findsOneWidget);
    expect(find.text('Mem0\nNeeds installing'), findsOneWidget);
    await tester.tap(find.text('Built-in only'));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /bots/default/memory-provider').single.body, {
      'provider': '',
    });
    expect(find.byKey(const ValueKey('integrations-restart')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('memory-more')));
    await tester.pumpAndSettle();
    expect(
      find.text('route:/settings/integrations/plugins?category=memory'),
      findsOneWidget,
    );
  });

  testWidgets('a memory provider: fields by condition, secrets kept, saved', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /bots/default/memory-providers': (_) => {
        'active': '',
        'providers': <Object>[],
      },
      'GET /bots/default/memory-providers/honcho': (_) => {
        'name': 'honcho',
        'label': 'Honcho',
        'fields': [
          field(
            'mode',
            'select',
            value: 'cloud',
            options: [
              {'value': 'cloud', 'label': 'Cloud'},
              {'value': 'local', 'label': 'Local'},
            ],
          ),
          field(
            'base_url',
            'text',
            when: [
              {'key': 'mode', 'value': 'local'},
            ],
          ),
          field('api_key', 'secret', set: true),
        ],
      },
      'PUT /bots/default/memory-providers/honcho': (_) => {
        'active': 'honcho',
        'restartRequired': true,
      },
    });
    await pumpControl(
      tester,
      const MemoryProviderScreen(botId: 'default', name: 'honcho'),
      companion: c,
    );
    expect(find.text('Saved — type to replace it'), findsOneWidget);
    expect(find.byKey(const ValueKey('field-base_url')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('field-mode')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('field-base_url')),
      'http://honcho:8000',
    );
    await tester.tap(find.byKey(const ValueKey('memory-save')));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /bots/default/memory-providers/honcho').single.body, {
      'values': {'mode': 'local', 'base_url': 'http://honcho:8000'},
    });
    expect(find.text('Honcho saved and in use'), findsOneWidget);
  });

  testWidgets('plugin catalog: filters, installs and says what it needs', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /plugins/catalog': (o) => {
        'total': 1,
        'entries': [
          {
            'name': 'mem0',
            'title': 'Mem0',
            'description': 'Memory layer',
            'tier': 'verified',
            'category': 'memory',
            'version': null,
            'docsUrl': null,
            'requiresEnv': ['MEM0_API_KEY'],
            'installed': false,
            'updateAvailable': false,
          },
        ],
      },
      'POST /plugins/install': (_) => {
        'ok': true,
        'name': 'mem0',
        'enabled': true,
        'restartRequired': true,
        'missingEnv': ['MEM0_API_KEY'],
        'warnings': <String>[],
        'error': null,
      },
      'GET /plugins': (_) => <Object>[],
    });
    await pumpControl(
      tester,
      const PluginCatalogScreen(category: 'memory'),
      companion: c,
    );
    expect(c.callsTo('GET /plugins/catalog').last.query, {
      'category': 'memory',
      'limit': 100,
    });
    expect(
      find.text('Memory layer\nVerified · Memory · needs a key'),
      findsOneWidget,
    );
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /plugins/install').single.body, {
      'catalogName': 'mem0',
    });
    expect(find.text('mem0 installed'), findsOneWidget);
    expect(find.text('MEM0_API_KEY'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('integrations-restart')), findsOneWidget);
  });

  testWidgets('add MCP server: a suggestion with a token', (tester) async {
    final c = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /mcp-catalog': (_) => [
        {
          'id': 'github',
          'name': 'GitHub',
          'description': 'Repos and issues',
          'transport': 'http',
          'url': 'https://api.githubcopilot.com/mcp/',
          'auth': 'header',
          'docsUrl': null,
        },
      ],
      'POST /mcp-servers': (_) => {
        'added': ['scout'],
        'restartRequired': true,
      },
    });
    await pumpControl(
      tester,
      const AddMcpServerScreen(botId: 'scout'),
      companion: c,
    );
    await tester.tap(find.text('GitHub'));
    await tester.pump();
    expect(find.byKey(const ValueKey('mcp-token')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('mcp-token')), 'ghp_x');
    await tester.pump();
    await reveal(tester, find.byKey(const ValueKey('mcp-add')));
    await tester.tap(find.byKey(const ValueKey('mcp-add')));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /mcp-servers').single.body, {
      'name': 'github',
      'url': 'https://api.githubcopilot.com/mcp/',
      'auth': 'header',
      'bearerToken': 'ghp_x',
      'bots': ['scout'],
    });
  });

  testWidgets('add MCP server: OAuth signs in on the phone', (tester) async {
    final opened = <Uri>[];
    var status = 'authorization_required';
    final c = FakeCompanion({
      'GET /mcp-catalog': (_) => <Object>[],
      'POST /mcp-servers': (_) => {
        'added': ['default', 'scout'],
        'restartRequired': true,
      },
      'POST /mcp-servers/linear/sign-in': (_) => {
        'flowId': 'flow-1234567890',
        'bot': 'default',
        'status': 'authorization_required',
        'authorizationUrl': 'https://mcp.linear.app/authorize?state=s',
        'error': null,
      },
      'GET /mcp-servers/linear/sign-in/flow-1234567890': (_) => {
        'flowId': 'flow-1234567890',
        'bot': 'default',
        'status': status,
        'authorizationUrl': null,
        'error': null,
      },
      'GET /mcp-servers': (_) => <Object>[],
    });
    await pumpControl(
      tester,
      const AddMcpServerScreen(),
      companion: c,
      overrides: [
        openLinkProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
    await tester.enterText(find.byKey(const ValueKey('mcp-name')), 'linear');
    await tester.enterText(
      find.byKey(const ValueKey('mcp-url')),
      'https://mcp.linear.app/mcp',
    );
    await tester.tap(find.text('OAuth'));
    await tester.pump();
    await reveal(tester, find.byKey(const ValueKey('mcp-add')));
    await tester.tap(find.byKey(const ValueKey('mcp-add')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(c.callsTo('POST /mcp-servers').single.body, {
      'name': 'linear',
      'url': 'https://mcp.linear.app/mcp',
      'auth': 'oauth',
    });
    expect(c.callsTo('POST /mcp-servers/linear/sign-in').single.body, {
      'bot': 'default',
    });
    expect(opened.single.host, 'mcp.linear.app');
    expect(
      find.text('Finish signing in in your browser, then come back.'),
      findsOneWidget,
    );
    status = 'approved';
    await tester.pump(mcpSignInPollEvery);
    await tester.pump();
    expect(find.text('Signed in to linear'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  });

  testWidgets('capabilities: an MCP server\'s tools, and its removal', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /skills': (_) => <Object>[],
      'GET /plugins': (_) => <Object>[],
      'GET /mcp-servers': (_) => [
        mcpServer('docs', exclude: ['wipe']),
      ],
      'POST /mcp-servers/docs/test': (_) => {
        'ok': true,
        'error': null,
        'tools': ['read', 'write'],
      },
      'PUT /mcp-servers/docs/tools': (_) => {'restartRequired': true},
      'DELETE /mcp-servers/docs': (_) => {'restartRequired': true},
    });
    await pumpControl(
      tester,
      const CapabilitiesScreen(tab: 'mcp'),
      companion: c,
    );
    expect(find.byKey(const ValueKey('mcp-add-server')), findsOneWidget);
    await tester.tap(find.text('docs'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Every tool but: wipe'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mcp-tools')));
    await tester.pumpAndSettle();
    // 'wipe' was left out: listed, unticked.
    await tester.tap(find.byKey(const ValueKey('tool-wipe')));
    await tester.tap(find.byKey(const ValueKey('tool-write')));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /mcp-servers/docs/tools').single.body, {
      'exclude': ['write'],
    });
    expect(find.byKey(const ValueKey('integrations-restart')), findsOneWidget);

    await tester.tap(find.text('docs'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mcp-remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(c.callsTo('DELETE /mcp-servers/docs').single.query, isEmpty);
  });

  testWidgets('capabilities: updates a plugin, and all of them', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /skills': (_) => <Object>[],
      'GET /mcp-servers': (_) => <Object>[],
      'GET /plugins': (_) => [
        {
          'name': 'honcho',
          'description': 'Memory',
          'version': '1.0',
          'source': 'git',
          'enabledFor': ['default'],
          'needsAuth': false,
          'canRemove': true,
          'canUpdate': true,
        },
      ],
      'POST /plugins/honcho/update': (_) => {
        'status': 'updated',
        'restartRequired': true,
        'error': null,
      },
      'POST /plugins/update-all': (_) => {
        'results': [
          {'name': 'honcho', 'status': 'current', 'detail': ''},
          {'name': 'weather', 'status': 'needs_review', 'detail': 'x'},
        ],
        'restartRequired': false,
      },
    });
    await pumpControl(
      tester,
      const CapabilitiesScreen(tab: 'plugins'),
      companion: c,
    );
    await tester.tap(find.text('honcho'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plugin-update')));
    await tester.pumpAndSettle();
    expect(c.callsTo('POST /plugins/honcho/update'), hasLength(1));
    expect(find.text('honcho updated'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plugins-update-all')));
    await tester.pumpAndSettle();
    expect(
      find.text('No plugins updated. Not updated: weather.'),
      findsOneWidget,
    );
  });

  testWidgets('fallbacks and routing: reorders, saves, sets routing', (
    tester,
  ) async {
    final c = FakeCompanion({
      'GET /bots': (_) => bots,
      'GET /models/routing': (_) => {
        'bot': 'default',
        'fallbacks': [
          {'provider': 'openrouter', 'model': 'qwen/qwen3', 'custom': false},
          {'provider': 'custom', 'model': 'local-llm', 'custom': true},
        ],
        'routing': {
          'sort': 'price',
          'only': <String>[],
          'ignore': ['deepinfra'],
          'order': <String>[],
          'requireParameters': false,
          'denyDataCollection': false,
        },
      },
      'PUT /models/fallbacks': (_) => {'restartRequired': false},
      'PUT /models/routing': (_) => {'restartRequired': true},
    });
    await pumpControl(tester, const ModelRoutingScreen(), companion: c);
    expect(find.text('2. custom · custom endpoint'), findsOneWidget);
    await tester.tap(find.byTooltip('Move up').last);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('fallbacks-save')));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /models/fallbacks').single.body, {
      'fallbacks': [
        {'provider': 'custom', 'model': 'local-llm'},
        {'provider': 'openrouter', 'model': 'qwen/qwen3'},
      ],
    });
    await reveal(tester, find.text('Latency'));
    await tester.tap(find.text('Latency'));
    await reveal(tester, dsSwitch('No data retention'));
    await tester.tap(dsSwitch('No data retention'));
    await tester.pump();
    await reveal(tester, find.byKey(const ValueKey('routing-save')));
    await tester.tap(find.byKey(const ValueKey('routing-save')));
    await tester.pumpAndSettle();
    expect(c.callsTo('PUT /models/routing').single.body, {
      'sort': 'latency',
      'only': <String>[],
      'ignore': ['deepinfra'],
      'order': <String>[],
      'requireParameters': false,
      'denyDataCollection': true,
    });
    expect(find.byKey(const ValueKey('integrations-restart')), findsOneWidget);
  });
}
