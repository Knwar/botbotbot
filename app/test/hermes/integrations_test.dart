import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/hermes/backend/messaging/pairing.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hermes.dart';
import 'support/fake_hermes_integrations.dart';

/// The integrations, messaging, library, webhooks and usage handlers through
/// the generated client, against a fake Hermes with two bots (`default` and
/// `scout`). The calls that need the internet on the machine (catalog
/// installs, the skills hub, MCP sign-in, Telegram and WhatsApp setup,
/// memory provider setup) are covered here only.
void main() {
  late FakeHermesServer server;
  late FakeIntegrations fake;
  late HermesMachine machine;
  late ApiClient api;

  setUp(() async {
    server = await FakeHermesServer.start();
    server.hermes
      ..addProfile('scout', displayName: 'Scout')
      ..profiles[0]['path'] = '/opt/data'
      ..profiles[1]['path'] = '/opt/data/profiles/scout';
    fake = FakeIntegrations(server.hermes).install();
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({
      ServerStore.urlKey: server.address,
    });
    machine = HermesMachine(address: server.address);
    await machine.credentials.write(
      await machine.signIn.withPassword(
        username: 'admin',
        password: 'secret-pw',
      ),
    );
    api = CompanionApi(
      Dio(BaseOptions(baseUrl: server.address))
        ..httpClientAdapter = machine.adapter,
    ).api;
  });
  tearDown(() async {
    await machine.close();
    await server.close();
  });

  Future<(int?, String?)> problem(Future<Object?> call) async {
    try {
      await call;
    } on DioException catch (e) {
      final data = e.response?.data;
      return (
        e.response?.statusCode,
        data is Map ? data['code'] as String? : null,
      );
    }
    fail('expected an error');
  }

  group('skills', () {
    setUp(() {
      fake.skills['default'] = [
        {
          'name': 'zeta',
          'description': 'Z',
          'enabled': true,
          'provenance': 'bundled',
        },
        {
          'name': 'notes',
          'description': 'Mine',
          'enabled': true,
          'category': 'productivity',
        },
      ];
      fake.skills['scout'] = [
        {'name': 'notes', 'description': 'Mine', 'enabled': false},
      ];
    });

    test('merged across bots, own skills first', () async {
      final skills = await api.listSkills();
      expect([for (final s in skills) s.name], ['notes', 'zeta']);
      expect(skills.first.installedFor, ['default', 'scout']);
      expect(skills.first.enabledFor, ['default']);
    });

    test('switched for one bot only', () async {
      await api.setSkill(
        name: 'notes',
        body: const CapabilityToggle(enabled: true, bots: ['scout']),
      );
      expect(fake.skills['scout']!.single['enabled'], isTrue);
      expect(server.hermes.calls, contains('PUT /api/skills/toggle'));
      final again = await api.listSkills();
      expect(again.first.enabledFor, ['default', 'scout']);
    });

    test('hub: featured, a search, an install on every bot', () async {
      fake.hubFeatured.add({
        'name': 'pdf-tools',
        'description': 'PDFs',
        'identifier': 'official/pdf-tools',
        'source': 'official',
        'trust_level': 'builtin',
        'tags': ['pdf'],
      });
      fake.hubResults.add({
        'name': 'weather',
        'description': 'Forecasts',
        'identifier': 'skills-sh/weather',
        'source': 'skills.sh',
        'trust_level': 'community',
      });
      final featured = await api.searchSkillsHub();
      expect(featured.single.identifier, 'official/pdf-tools');
      expect(featured.single.tags, ['pdf']);
      final found = await api.searchSkillsHub(q: 'weath');
      expect(found.single.trustLevel, 'community');
      final started = await api.installHubSkill(
        body: const HubInstall(identifier: 'skills-sh/weather'),
      );
      expect(started.started, ['default', 'scout']);
      expect(fake.hubInstalls.map((i) => i['profile']), ['default', 'scout']);
      expect(
        (await problem(
          api.installHubSkill(body: const HubInstall(identifier: '../x')),
        )).$1,
        400,
      );
    });
  });

  group('plugins', () {
    setUp(() {
      fake.plugins.addAll([
        {
          'name': 'kanban',
          'description': 'Boards',
          'runtime_status': 'enabled',
          'can_remove': true,
        },
        {
          'name': 'spotify',
          'runtime_status': 'disabled',
          'auth_required': true,
        },
        {'name': 'gone', 'removed_reason': 'removed'},
      ]);
      fake.config['scout'] = {
        'plugins': {
          'enabled': ['spotify'],
          'disabled': ['kanban'],
        },
      };
    });

    test('listed with the bots that have each on', () async {
      final plugins = await api.listPlugins();
      expect([for (final p in plugins) p.name], ['kanban', 'spotify']);
      expect(plugins[0].enabledFor, ['default']);
      expect(plugins[1].enabledFor, ['scout']);
      expect(plugins[1].needsAuth, isTrue);
    });

    test("switched in each bot's config", () async {
      final r = await api.setPlugin(
        name: 'kanban',
        body: const CapabilityToggle(enabled: true, bots: ['scout']),
      );
      expect(r.restartRequired, isTrue);
      final plugins = fake.config['scout']!['plugins']! as Map;
      expect(plugins['enabled'], containsAll(['spotify', 'kanban']));
      expect(plugins['disabled'], isEmpty);
      expect(fake.config['default'], isNull);
    });

    test('catalog: searched, installed first, cut to the limit', () async {
      fake.pluginCatalog.addAll([
        {
          'name': 'b-community',
          'description': 'Notes sync',
          'tier': 'community',
        },
        {'name': 'a-official', 'title': 'Notes', 'tier': 'official'},
        {
          'name': 'c-installed',
          'description': 'notes',
          'tier': 'community',
          'installed': true,
          'capabilities': {
            'requires_env': ['C_KEY'],
          },
        },
        {'name': 'other', 'description': 'Unrelated'},
      ]);
      final c = await api.getPluginCatalog(q: 'notes', limit: 2);
      expect(c.total, 3);
      expect(
        [for (final e in c.entries) e.name],
        ['c-installed', 'a-official'],
      );
      expect(c.entries.first.requiresEnv, ['C_KEY']);
      expect(c.entries.first.installed, isTrue);
    });

    test(
      'install from the catalog: keys hidden; a refusal is ok false',
      () async {
        fake.pluginCatalog.add({'name': 'kanban2'});
        final ok = await api.installPlugin(
          body: const InstallPluginRequest(catalogName: 'kanban2'),
        );
        expect(ok.ok, isTrue);
        expect(ok.name, 'kanban2');
        expect(ok.missingEnv, ['EXAMPLE_API_KEY']);
        expect(ok.warnings.single, isNot(contains('abcdef1234567890')));
        expect(fake.pluginInstalls.single['enable'], isTrue);
        fake.refusedInstalls['bad'] = 'not in the catalog';
        final no = await api.installPlugin(
          body: const InstallPluginRequest(catalogName: 'bad'),
        );
        expect(no.ok, isFalse);
        expect(no.error, 'not in the catalog');
        expect(
          (await problem(
            api.installPlugin(
              body: const InstallPluginRequest(
                catalogName: 'a',
                identifier: 'b',
              ),
            ),
          )).$1,
          400,
        );
      },
    );

    test('updates: one held for review; all with an unknown status', () async {
      expect(
        (await api.updatePlugin(name: 'held')).status.value,
        'needs_review',
      );
      final current = await api.updatePlugin(name: 'current');
      expect(current.status.value, 'current');
      expect(current.restartRequired, isFalse);
      final updated = await api.updatePlugin(name: 'kanban');
      expect(updated.status.value, 'updated');
      expect(updated.restartRequired, isTrue);
      final all = await api.updateAllPlugins();
      expect(
        [for (final r in all.results) r.status.value],
        ['updated', 'current', 'failed'],
      );
      expect(all.restartRequired, isTrue);
    });

    test('removed', () async {
      await api.removePlugin(name: 'kanban');
      expect(
        server.hermes.calls,
        contains('DELETE /api/dashboard/agent-plugins/kanban'),
      );
    });
  });

  group('MCP servers', () {
    test('the suggestions are the app list', () async {
      final c = await api.listMcpCatalog();
      expect(c.map((e) => e.id), containsAll(['github', 'linear']));
    });

    test('added to one bot, listed, tested, filtered, removed', () async {
      final added = await api.addMcpServer(
        body: const McpServerCreate(
          name: 'docs',
          url: 'https://mcp.example/mcp?token=abc',
          auth: McpServerCreateAuth.none,
          bots: ['scout'],
        ),
      );
      expect(added.added, ['scout']);
      final (status, code) = await problem(
        api.addMcpServer(
          body: const McpServerCreate(
            name: 'docs',
            url: 'https://mcp.example/mcp',
            bots: ['scout'],
          ),
        ),
      );
      expect((status, code), (409, 'mcp_server_exists'));
      final listed = (await api.listMcpServers()).single;
      expect(listed.installedFor, ['scout']);
      expect(listed.url, 'https://mcp.example/mcp');
      final t = await api.testMcpServer(name: 'docs', bot: 'scout');
      expect(t.tools, ['echo', 'shout']);
      await api.setMcpServerTools(
        name: 'docs',
        body: const McpToolFilter(include: ['echo']),
      );
      expect((await api.listMcpServers()).single.toolsInclude, ['echo']);
      await api.setMcpServer(
        name: 'docs',
        body: const CapabilityToggle(enabled: false),
      );
      expect((await api.listMcpServers()).single.enabledFor, isEmpty);
      await api.removeMcpServer(name: 'docs');
      expect(await api.listMcpServers(), isEmpty);
      expect(await problem(api.removeMcpServer(name: 'docs')), (
        404,
        'mcp_server_not_found',
      ));
    });

    test("sign-in: Hermes's own callback; the companion's is cleared", () async {
      fake.mcp['default'] = [
        {
          'name': 'linear',
          'transport': 'http',
          'auth': 'oauth',
          'enabled': true,
        },
      ];
      fake.config['default'] = {
        'mcp_servers': {
          'linear': {
            'url': 'https://mcp.linear.app/mcp',
            'oauth': {
              'redirect_uri':
                  'https://companion.example/mcp-servers/linear/oauth-callback',
            },
          },
        },
      };
      final flow = await api.startMcpSignIn(
        name: 'linear',
        body: const StartMcpSignInRequest(),
      );
      expect(flow.status.value, 'authorization_required');
      expect(flow.bot, 'default');
      expect(
        flow.authorizationUrl,
        contains('${server.address}/api/mcp/oauth/callback/linear'),
      );
      final linear =
          ((fake.config['default']!['mcp_servers']! as Map)['linear']! as Map);
      expect((linear['oauth']! as Map)['redirect_uri'], '');
      expect(linear['url'], 'https://mcp.linear.app/mcp');

      fake.flows[flow.flowId]!['status'] = 'approved';
      final now = await api.getMcpSignIn(name: 'linear', flowId: flow.flowId);
      expect(now.status.value, 'approved');
      expect(
        (await problem(api.getMcpSignIn(name: 'other', flowId: flow.flowId)))
            .$1,
        404,
      );
      await api.cancelMcpSignIn(name: 'linear', flowId: flow.flowId);
      expect(fake.flows, isEmpty);
      expect(
        await problem(
          api.startMcpSignIn(name: 'nope', body: const StartMcpSignInRequest()),
        ),
        (404, 'mcp_server_not_found'),
      );
    });

    test('the old callback route stays with the companion', () async {
      expect((await problem(api.mcpOAuthCallback(name: 'linear'))).$1, 501);
    });
  });

  group('tools and memory providers', () {
    test("a tool switched on leaves the bot's disabled list", () async {
      fake.toolsets['scout'] = [
        {'name': 'web', 'label': 'Web', 'enabled': true, 'configured': true},
        {'name': 'todo', 'label': 'Todo', 'enabled': true},
      ];
      fake.config['scout'] = {
        'agent': {
          'disabled_toolsets': ['todo', 'x'],
        },
      };
      final tools = await api.listBotTools(id: 'scout');
      expect(
        [for (final t in tools) (t.name, t.enabled)],
        [('web', true), ('todo', false)],
      );
      expect(tools.first.hasProviders, isTrue);
      final r = await api.setBotToolEnabled(
        id: 'scout',
        toolset: 'todo',
        body: const SetBotToolEnabledRequest(enabled: true),
      );
      expect(r.enabled, isTrue);
      expect((fake.config['scout']!['agent']! as Map)['disabled_toolsets'], [
        'x',
      ]);
      expect((await api.listBotTools(id: 'scout')).last.enabled, isTrue);
      expect(
        await problem(
          api.setBotToolEnabled(
            id: 'scout',
            toolset: 'nope',
            body: const SetBotToolEnabledRequest(enabled: true),
          ),
        ),
        (404, 'toolset_not_found'),
      );
      expect(await problem(api.listBotTools(id: 'ghost')), (
        404,
        'bot_not_found',
      ));
    });

    test(
      'memory provider setup: steps, a failure shown without keys',
      () async {
        final s = await api.setupMemoryProvider(
          id: 'scout',
          name: 'honcho',
          body: const SetupMemoryProviderRequest(values: {}),
        );
        expect(fake.memorySetups, ['scout/honcho']);
        expect(s.ok, isFalse);
        expect(s.steps.map((x) => x.status), ['ok', 'failed']);
        expect(s.steps.first.detail, isNull);
        expect(s.steps.last.detail, contains('rejected'));
        expect(s.steps.last.detail, isNot(contains('abcdef1234567890')));
      },
    );
  });

  group('messaging', () {
    setUp(() {
      fake.messaging['scout'] = {
        'platforms': [
          {
            'id': 'telegram',
            'name': 'Telegram',
            'enabled': true,
            'configured': true,
            'state': 'connected',
            'gateway_running': true,
            'env_vars': [
              {
                'key': 'TELEGRAM_BOT_TOKEN',
                'is_password': true,
                'is_set': true,
                'value': 'secret',
              },
              {
                'key': 'TELEGRAM_ALLOWED_USERS',
                'is_list': true,
                'is_set': true,
                'value': '111',
              },
            ],
          },
          {'id': 'api_server', 'name': 'API server'},
        ],
        'available': [
          {'name': 'matrix', 'title': 'Matrix', 'summary': 'Rooms'},
        ],
      };
    });

    test(
      'platforms without secrets or internal ones; saved; removed',
      () async {
        final m = await api.getBotMessaging(id: 'scout');
        expect(m.gatewayRunning, isTrue);
        expect(m.platforms.map((p) => p.id), ['telegram']);
        final fields = {for (final f in m.platforms.single.fields) f.key: f};
        expect(fields['TELEGRAM_BOT_TOKEN']!.value, isNull);
        expect(fields['TELEGRAM_BOT_TOKEN']!.set2, isTrue);
        expect(fields['TELEGRAM_ALLOWED_USERS']!.value, '111');
        expect(m.available.single.name, 'matrix');

        final saved = await api.updateMessagingPlatform(
          id: 'scout',
          platform: 'telegram',
          body: const MessagingPlatformUpdate(
            values: {'TELEGRAM_ALLOWED_USERS': ' 111,222 ', 'TELEGRAM_X': ''},
          ),
        );
        expect(saved.restartNeeded, isTrue);
        expect(fake.messagingSaves['scout/telegram']!['env'], {
          'TELEGRAM_ALLOWED_USERS': '111,222',
        });
        await api.removeMessagingPlatform(id: 'scout', platform: 'telegram');
        final off = fake.messagingSaves['scout/telegram']!;
        expect(off['enabled'], isFalse);
        expect(off['clear_env'], [
          'TELEGRAM_BOT_TOKEN',
          'TELEGRAM_ALLOWED_USERS',
        ]);
        expect(
          await problem(
            api.updateMessagingPlatform(
              id: 'scout',
              platform: 'api_server',
              body: const MessagingPlatformUpdate(),
            ),
          ),
          (404, 'platform_not_found'),
        );
      },
    );

    test(
      'Telegram setup: followed and applied by the bot that began it',
      () async {
        final s = await api.startTelegramSetup(
          id: 'scout',
          body: const TelegramSetupStart(botName: 'Scout'),
        );
        expect(s.deepLink, startsWith('https://t.me/'));
        expect(s.qrPayload, s.deepLink);
        expect(
          await problem(
            api.getTelegramSetup(id: 'default', setupId: s.setupId),
          ),
          (404, 'setup_not_found'),
        );
        expect(
          (await api.getTelegramSetup(
            id: 'scout',
            setupId: s.setupId,
          )).status.value,
          'waiting',
        );
        fake.onboarding[s.setupId]!
          ..['status'] = 'ready'
          ..['bot_username'] = 'scout_bot'
          ..['owner_user_id'] = '42';
        final ready = await api.getTelegramSetup(
          id: 'scout',
          setupId: s.setupId,
        );
        expect(ready.status.value, 'ready');
        expect(ready.ownerUserId, '42');
        expect(
          (await problem(
            api.applyTelegramSetup(
              id: 'scout',
              setupId: s.setupId,
              body: const TelegramSetupApply(allowedUserIds: ['alice']),
            ),
          )).$1,
          400,
        );
        final applied = await api.applyTelegramSetup(
          id: 'scout',
          setupId: s.setupId,
          body: const TelegramSetupApply(allowedUserIds: ['42', '42']),
        );
        expect(applied.restartNeeded, isTrue);
        expect(applied.botUsername, 'scout_bot');
        expect(fake.messagingSaves['scout/telegram'], {
          'allowed_user_ids': ['42'],
          'profile': 'scout',
        });
        expect(
          await problem(api.getTelegramSetup(id: 'scout', setupId: s.setupId)),
          (404, 'setup_not_found'),
        );
      },
    );

    test('a setup Hermes dropped is expired; WhatsApp too', () async {
      final t = await api.startTelegramSetup(
        id: 'scout',
        body: const TelegramSetupStart(),
      );
      fake.onboarding.clear();
      expect(
        (await api.getTelegramSetup(
          id: 'scout',
          setupId: t.setupId,
        )).status.value,
        'expired',
      );
      final w = await api.startWhatsAppSetup(
        id: 'scout',
        body: const WhatsAppSetupStart(),
      );
      expect(w.status, 'starting');
      fake.onboarding[w.setupId]!
        ..['status'] = 'qr'
        ..['qr_payload'] = '2@abc';
      final qr = await api.getWhatsAppSetup(id: 'scout', setupId: w.setupId);
      expect(qr.qrPayload, '2@abc');
      await api.cancelWhatsAppSetup(id: 'scout', setupId: w.setupId);
      expect(fake.onboarding, isEmpty);
      expect(
        await problem(api.getWhatsAppSetup(id: 'scout', setupId: w.setupId)),
        (404, 'setup_not_found'),
      );
    });
  });

  group('pairing', () {
    setUp(() {
      fake.pairing['scout'] = {
        'pending': [
          {
            'platform': 'telegram',
            'request_id': 'r1',
            'user_id': '111',
            'user_name': 'Ann',
            'age_minutes': 5,
          },
          {
            'platform': 'telegram',
            'request_id': 'r2',
            'user_id': '222',
            'user_name': '',
            'age_minutes': 1,
          },
          {
            'platform': 'api_server',
            'request_id': 'r3',
            'user_id': 'x',
            'age_minutes': 1,
          },
          {
            'platform': 'telegram',
            'code': 'LEGACY1',
            'user_id': '333',
            'age_minutes': 1,
          },
        ],
        'approved': [],
      };
    });

    test('every bot, newest first; deny, approve, again, revoke', () async {
      final all = await api.listPairingRequests();
      expect([for (final r in all) r.requestId], ['r2', 'r1']);
      expect(all.first.botId, 'scout');
      expect(all.first.userName, isNull);
      expect(all.first.firstSeenAt.second, 0);

      await api.denyPairing(
        id: 'scout',
        body: const PairingAnswer(platform: 'telegram', requestId: 'r1'),
      );
      expect(
        [for (final r in await api.listPairingRequests()) r.requestId],
        ['r2'],
      );
      final meta =
          server.hermes.profiles[1]['ui_meta']! as Map<String, Object?>;
      expect(((meta[deniedKey]! as Map)['denied']! as List).single, {
        'platform': 'telegram',
        'requestId': 'r1',
        'at': isA<int>(),
      });

      await api.approvePairing(
        id: 'scout',
        body: const PairingAnswer(platform: 'telegram', requestId: 'r2'),
      );
      final access = await api.getBotAccess(id: 'scout');
      expect(access.pending, isEmpty);
      expect(access.approved.single.userId, '222');
      expect(access.approved.single.approvedAt, isNotNull);
      expect(
        await problem(
          api.approvePairing(
            id: 'scout',
            body: const PairingAnswer(platform: 'telegram', requestId: 'r2'),
          ),
        ),
        (410, 'expired'),
      );
      await api.revokePairing(
        id: 'scout',
        body: const PairingRevoke(platform: 'telegram', userId: '222'),
      );
      expect((await api.getBotAccess(id: 'scout')).approved, isEmpty);
    });

    test('old denials lapse', () async {
      server.hermes.profiles[1]['ui_meta'] = {
        deniedKey: {
          'denied': [
            {
              'platform': 'telegram',
              'requestId': 'r1',
              'at': DateTime.now()
                  .subtract(const Duration(hours: 4))
                  .millisecondsSinceEpoch,
            },
          ],
        },
      };
      expect(
        (await api.listPairingRequests()).map((r) => r.requestId),
        containsAll(['r1', 'r2']),
      );
    });
  });

  group('library', () {
    test("folders and chats' replies; a file outside the home stays", () async {
      final t = DateTime.utc(2026, 12, 19, 10).millisecondsSinceEpoch / 1000;
      fake.files['/opt/data/cache/images'] = [
        {'name': 'cat.png', 'size': 120, 'mtime': t},
        {'name': '.hidden.png', 'size': 1, 'mtime': t},
        {'name': 'sub', 'is_directory': true},
      ];
      fake.files['/opt/data/cache/images/sub'] = [
        {'name': 'dog.jpg', 'size': 99, 'mtime': t - 60},
      ];
      fake.files['/opt/data/work'] = [
        {'name': 'report.pdf', 'size': 3000, 'mtime': t - 3600},
      ];
      fake.sessions['default'] = [
        {'id': 's1', 'title': 'Reports', 'last_active': t, 'message_count': 2},
      ];
      fake.messages['s1'] = [
        {
          'role': 'assistant',
          'content': 'Here it is: MEDIA:/opt/data/work/report.pdf and MEDIA:/etc/passwd',
          'timestamp': t + 60,
        },
      ];
      final items = await api.listLibrary();
      expect(
        [for (final i in items) i.path],
        [
          '/opt/data/work/report.pdf',
          '/opt/data/cache/images/cat.png',
          '/opt/data/cache/images/sub/dog.jpg',
        ],
      );
      final report = items.first;
      expect(report.origin.value, 'reply');
      expect(report.sessionId, 's1');
      expect(report.sessionTitle, 'Reports');
      expect(report.kind.value, 'document');
      expect(items[1].origin.value, 'folder');
      expect(items[1].kind.value, 'image');
      final images = await api.listLibrary(kind: LibraryKind.image);
      expect(images.length, 2);

      await api.deleteLibraryFile(
        id: 'default',
        path: '/opt/data/cache/images/cat.png',
      );
      expect(fake.deletedFiles, ['/opt/data/cache/images/cat.png']);
      for (final path in [
        '/etc/passwd',
        '/opt/data/profiles/scout/cache/images/x.png',
        '/opt/data/.env',
      ]) {
        expect(
          await problem(api.deleteLibraryFile(id: 'default', path: path)),
          (404, 'media_not_found'),
          reason: path,
        );
      }
    });
  });

  group('webhooks', () {
    test('a local listener has no address to give out', () async {
      final w = await api.getWebhooks();
      expect(w.enabled, isFalse);
      expect(w.publicBaseUrl, isNull);
      expect(w.listenerPort, 8644);
      expect(
        await problem(
          api.createWebhook(
            body: const WebhookCreate(name: 'x', prompt: 'p'),
          ),
        ),
        (409, 'webhooks_off'),
      );
    });

    test('turned on, created, run, switched off, removed', () async {
      fake.webhooks['base_url'] = 'https://hooks.example:9000/';
      final on = await api.enableWebhooks();
      expect(on.restartRequired, isFalse);
      final created = await api.createWebhook(
        body: const WebhookCreate(name: 'New Issue', prompt: 'Look at {title}'),
      );
      expect(created.secret, startsWith('whsec-'));
      expect(created.webhook.name, 'new-issue');
      expect(
        created.webhook.url,
        'https://hooks.example:9000/webhooks/new-issue',
      );
      expect(
        await problem(
          api.createWebhook(
            body: const WebhookCreate(name: 'new-issue', prompt: 'p'),
          ),
        ),
        (409, 'webhook_exists'),
      );
      fake.sessions['default'] = [
        {
          'id': 'w1',
          'source': 'webhook',
          'user_id': 'webhook:new-issue',
          'title': 'Issue 7',
          'started_at': 1766138400,
          'preview': 'Issue 7 opened',
        },
      ];
      final w = await api.getWebhooks();
      expect(w.publicBaseUrl, 'https://hooks.example:9000');
      expect(w.listenerPort, 9000);
      expect(w.runs.single.route, 'new-issue');
      expect(w.subscriptions.single.lastRunAt, w.runs.single.startedAt);
      final off = await api.setWebhookEnabled(
        name: 'new-issue',
        body: const SetWebhookEnabledRequest(enabled: false),
      );
      expect(off.enabled, isFalse);
      await api.deleteWebhook(name: 'new-issue');
      expect((await api.getWebhooks()).subscriptions, isEmpty);
    });
  });

  group('usage', () {
    test('summed over bots; a bot without analytics says so', () async {
      fake.usage['default'] = {
        'totals': {
          'total_input': 100,
          'total_output': 50,
          'total_estimated_cost': 0.12345,
          'total_sessions': 2,
          'total_api_calls': 4,
        },
        'daily': [
          {
            'day': '2026-12-18',
            'input_tokens': 100,
            'output_tokens': 50,
            'estimated_cost': 0.12345,
            'sessions': 2,
            'api_calls': 4,
          },
        ],
      };
      fake.models['default'] = {
        'models': [
          {
            'model': 'claude-x',
            'provider': 'anthropic',
            'input_tokens': 100,
            'output_tokens': 50,
            'estimated_cost': 0.12345,
            'sessions': 2,
            'api_calls': 4,
          },
        ],
      };
      final u = await api.getUsage(days: 7);
      expect(u.days, 7);
      expect(u.totals.inputTokens, 100);
      expect(u.totals.costUsd, 0.1235);
      expect(
        [for (final b in u.bots) (b.botId, b.available)],
        [('default', true), ('scout', false)],
      );
      expect(u.daily.single.day, '2026-12-18');
      expect(u.models.single.botIds, ['default']);
      final one = await api.getUsage(bot: 'default');
      expect(one.bots.single.botId, 'default');
      expect(await problem(api.getUsage(bot: 'ghost')), (404, 'bot_not_found'));
    });
  });
}
