// Live smoke test of the integrations, messaging, library, webhooks and
// usage handlers against a real Hermes (Web Access with sign-in on). Not
// part of `flutter test` (it lives outside test/). Run from app/:
//
//   HERMES_URL=http://127.0.0.1:46120 HERMES_USER=admin HERMES_PASSWORD=... \
//   HERMES_SECOND_BOT=scout HERMES_MCP_COMMAND=/opt/hermes/.venv/bin/python \
//   HERMES_MCP_ARGS=/opt/data/m2/echo_mcp.py \
//   HERMES_LIBRARY_FILE=/opt/data/cache/images/m2-live.png \
//   HERMES_LIBRARY_REPLY=/opt/data/cache/documents/m2-report.pdf \
//   HERMES_CONTAINER=m2-hermes HERMES_DELIVER=/opt/data/m2/deliver.py \
//     flutter test tool/hermes_live/integrations_live_test.dart
//
// HERMES_SECOND_BOT is a second profile (the cross-bot calls), the MCP
// command a local MCP server to add, test and remove, and
// HERMES_LIBRARY_FILE a file already in a media folder of the main bot (the
// Library lists it, then deletes it), HERMES_LIBRARY_REPLY a file a chat's
// reply names (listed as from that chat). With HERMES_CONTAINER and
// HERMES_DELIVER (a script in it that posts a signed delivery to the local
// listener: `<route> <secret>`), the new webhook gets a run, which the list
// shows. Pending pairing requests on the second
// bot, if any, are denied (the first) and approved (the second), and the
// approved user is revoked again.
import 'dart:io';

import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

final _env = Platform.environment;
final address = _env['HERMES_URL'] ?? 'http://127.0.0.1:46120';
final user = _env['HERMES_USER'] ?? 'admin';
final password = _env['HERMES_PASSWORD'] ?? '';
final second = _env['HERMES_SECOND_BOT'] ?? 'scout';
final mcpCommand = _env['HERMES_MCP_COMMAND'];
final mcpArgs = (_env['HERMES_MCP_ARGS'] ?? '')
    .split(' ')
    .where((a) => a.isNotEmpty)
    .toList();
final libraryFile = _env['HERMES_LIBRARY_FILE'];
final libraryReply = _env['HERMES_LIBRARY_REPLY'];
final container = _env['HERMES_CONTAINER'];
final deliver = _env['HERMES_DELIVER'];

void log(String step, Object what) => stdout.writeln('[$step] $what');

void main() {
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});

  late HermesMachine machine;
  late api.ApiClient client;

  setUpAll(() async {
    machine = HermesMachine(address: address);
    await machine.credentials.write(
      await machine.signIn.withPassword(username: user, password: password),
    );
    client = api.CompanionApi(
      Dio(BaseOptions(baseUrl: address))..httpClientAdapter = machine.adapter,
    ).api;
  });
  tearDownAll(() => machine.close());

  test('skills: list, switch one off and on for one bot', () async {
    final skills = await client.listSkills();
    log('GET /skills', '${skills.length} skills, first ${skills.first.name}');
    final s = skills.firstWhere((s) => s.enabledFor.contains(second));
    expect(s.installedFor, contains('default'));
    await client.setSkill(
      name: s.name,
      body: api.CapabilityToggle(enabled: false, bots: [second]),
    );
    var now = (await client.listSkills()).firstWhere((x) => x.name == s.name);
    log('PUT /skills/${s.name} off', 'on for ${now.enabledFor}');
    expect(now.enabledFor, isNot(contains(second)));
    expect(now.enabledFor, contains('default'));
    await client.setSkill(
      name: s.name,
      body: api.CapabilityToggle(enabled: true, bots: [second]),
    );
    now = (await client.listSkills()).firstWhere((x) => x.name == s.name);
    log('PUT /skills/${s.name} on', 'on for ${now.enabledFor}');
    expect(now.enabledFor, contains(second));
  });

  test('plugins: list, switch one per bot', () async {
    final plugins = await client.listPlugins();
    log(
      'GET /plugins',
      '${plugins.length}: ${plugins.take(4).map((p) => p.name)}',
    );
    expect(plugins, isNotEmpty);
    final p = plugins.firstWhere((p) => p.enabledFor.contains(second));
    final off = await client.setPlugin(
      name: p.name,
      body: api.CapabilityToggle(enabled: false, bots: [second]),
    );
    var now = (await client.listPlugins()).firstWhere((x) => x.name == p.name);
    log(
      'PUT /plugins/${p.name} off',
      'restart ${off.restartRequired}, on for ${now.enabledFor}',
    );
    expect(now.enabledFor, isNot(contains(second)));
    await client.setPlugin(
      name: p.name,
      body: api.CapabilityToggle(enabled: true, bots: [second]),
    );
    now = (await client.listPlugins()).firstWhere((x) => x.name == p.name);
    expect(now.enabledFor, contains(second));
  });

  test('MCP: catalog; add, list, test, filter and remove a server', () async {
    final catalog = await client.listMcpCatalog();
    log('GET /mcp-catalog', catalog.map((c) => c.id).join(', '));
    if (mcpCommand == null) {
      markTestSkipped('HERMES_MCP_COMMAND not set');
      return;
    }
    const name = 'm2-live-echo';
    final added = await client.addMcpServer(
      body: api.McpServerCreate(
        name: name,
        command: mcpCommand,
        args: mcpArgs,
        env: const {},
        bots: [second],
      ),
    );
    log('POST /mcp-servers', 'added to ${added.added}');
    expect(added.added, [second]);
    final listed = (await client.listMcpServers()).firstWhere(
      (s) => s.name == name,
    );
    log(
      'GET /mcp-servers',
      '${listed.name} ${listed.transport} on ${listed.installedFor}',
    );
    expect(listed.installedFor, [second]);
    final t = await client.testMcpServer(name: name, bot: second);
    log(
      'POST /mcp-servers/$name/test',
      'ok=${t.ok} tools=${t.tools} ${t.error ?? ''}',
    );
    expect(t.ok, isTrue);
    expect(t.tools, containsAll(['echo', 'shout']));
    await client.setMcpServerTools(
      name: name,
      body: api.McpToolFilter(include: ['echo'], bots: [second]),
    );
    final filtered = (await client.listMcpServers()).firstWhere(
      (s) => s.name == name,
    );
    log('PUT /mcp-servers/$name/tools', 'include ${filtered.toolsInclude}');
    expect(filtered.toolsInclude, ['echo']);
    await client.setMcpServer(
      name: name,
      body: api.CapabilityToggle(enabled: false, bots: [second]),
    );
    final off = (await client.listMcpServers()).firstWhere(
      (s) => s.name == name,
    );
    expect(off.enabledFor, isEmpty);
    await client.removeMcpServer(name: name);
    final gone = await client.listMcpServers();
    log('DELETE /mcp-servers/$name', 'left: ${gone.map((s) => s.name)}');
    expect(gone.any((s) => s.name == name), isFalse);
  });

  test('tools: list, read one, switch one off and on', () async {
    final tools = await client.listBotTools(id: second);
    log(
      'GET /bots/$second/tools',
      tools.map((t) => '${t.name}${t.enabled ? '' : ' (off)'}').join(', '),
    );
    final web = await client.getBotTool(id: second, toolset: 'web');
    log(
      'GET /bots/$second/tools/web',
      'active=${web.activeProvider} providers=${web.providers.map((p) => '${p.name}:${p.status.value}')}',
    );
    expect(web.providers, isNotEmpty);
    final todo = tools.firstWhere((t) => t.name == 'todo');
    expect(todo.enabled, isTrue);
    await client.setBotToolEnabled(
      id: second,
      toolset: 'todo',
      body: const api.SetBotToolEnabledRequest(enabled: false),
    );
    var now = (await client.listBotTools(id: second))
        .firstWhere((t) => t.name == 'todo');
    log('PUT /bots/$second/tools/todo off', 'enabled=${now.enabled}');
    expect(now.enabled, isFalse);
    // The main bot keeps it.
    expect(
      (await client.listBotTools(id: 'default'))
          .firstWhere((t) => t.name == 'todo')
          .enabled,
      isTrue,
    );
    await client.setBotToolEnabled(
      id: second,
      toolset: 'todo',
      body: const api.SetBotToolEnabledRequest(enabled: true),
    );
    now = (await client.listBotTools(id: second))
        .firstWhere((t) => t.name == 'todo');
    expect(now.enabled, isTrue);
    final setup = await client.getBotToolSetup(id: second, toolset: 'browser');
    log(
      'GET /bots/$second/tools/browser/setup',
      'running=${setup.running} exit=${setup.exitCode}',
    );
  });

  test('memory providers: list', () async {
    final m = await client.listMemoryProviders(id: second);
    log(
      'GET /bots/$second/memory-providers',
      'active="${m.active}" ${m.providers.map((p) => '${p.name}:${p.status.value}')}',
    );
  });

  test('messaging: platforms, pairing (deny, approve, revoke)', () async {
    final m = await client.getBotMessaging(id: second);
    log(
      'GET /bots/$second/messaging',
      'gateway=${m.gatewayRunning} ${m.platforms.length} platforms, ${m.available.length} in the catalog',
    );
    expect(m.platforms.any((p) => p.id == 'telegram'), isTrue);
    expect(m.platforms.any((p) => p.id == 'api_server'), isFalse);
    final telegram = m.platforms.firstWhere((p) => p.id == 'telegram');
    expect(
      telegram.fields.firstWhere((f) => f.key == 'TELEGRAM_BOT_TOKEN').value,
      isNull,
    );
    final saved = await client.updateMessagingPlatform(
      id: second,
      platform: 'telegram',
      body: const api.MessagingPlatformUpdate(
        values: {'TELEGRAM_ALLOWED_USERS': '111,222'},
      ),
    );
    log(
      'PUT /bots/$second/messaging/telegram',
      'restart=${saved.restartNeeded} state=${saved.state}',
    );
    final after = (await client.getBotMessaging(id: second)).platforms
        .firstWhere((p) => p.id == 'telegram');
    expect(
      after.fields.firstWhere((f) => f.key == 'TELEGRAM_ALLOWED_USERS').value,
      '111,222',
    );
    await client.updateMessagingPlatform(
      id: second,
      platform: 'telegram',
      body: const api.MessagingPlatformUpdate(
        clear: ['TELEGRAM_ALLOWED_USERS'],
      ),
    );

    final all = await client.listPairingRequests();
    log(
      'GET /pairing-requests',
      all
          .map((r) => '${r.botId}/${r.platform}/${r.userName} ${r.firstSeenAt}')
          .join('; '),
    );
    final access = await client.getBotAccess(id: second);
    log(
      'GET /bots/$second/messaging/access',
      'pending ${access.pending.length}, approved ${access.approved.length}',
    );
    if (access.pending.length < 2) {
      log('pairing', 'fewer than two pending requests: deny/approve not tried');
      return;
    }
    final [deny, approve, ...] = access.pending;
    await client.denyPairing(
      id: second,
      body: api.PairingAnswer(
        platform: deny.platform,
        requestId: deny.requestId,
      ),
    );
    final afterDeny = await client.listPairingRequests();
    log('POST deny', 'left: ${afterDeny.map((r) => r.userName)}');
    expect(afterDeny.any((r) => r.requestId == deny.requestId), isFalse);
    expect(afterDeny.any((r) => r.requestId == approve.requestId), isTrue);
    await client.approvePairing(
      id: second,
      body: api.PairingAnswer(
        platform: approve.platform,
        requestId: approve.requestId,
      ),
    );
    final afterApprove = await client.getBotAccess(id: second);
    log(
      'POST approve',
      'approved: ${afterApprove.approved.map((u) => '${u.userName} ${u.approvedAt}')}',
    );
    expect(
      afterApprove.approved.any((u) => u.userId == approve.userId),
      isTrue,
    );
    try {
      await client.approvePairing(
        id: second,
        body: api.PairingAnswer(
          platform: approve.platform,
          requestId: approve.requestId,
        ),
      );
      fail('approving twice should be expired');
    } on DioException catch (e) {
      log(
        'approve again',
        '${e.response?.statusCode} ${(e.response?.data as Map?)?['code']}',
      );
      expect(e.response?.statusCode, 410);
    }
    await client.revokePairing(
      id: second,
      body: api.PairingRevoke(
        platform: approve.platform,
        userId: approve.userId,
      ),
    );
    final afterRevoke = await client.getBotAccess(id: second);
    expect(
      afterRevoke.approved.any((u) => u.userId == approve.userId),
      isFalse,
    );
    log('POST revoke', 'approved left: ${afterRevoke.approved.length}');
  });

  test('library: list (and delete the given file)', () async {
    final items = await client.listLibrary();
    log(
      'GET /library',
      items
          .take(5)
          .map(
            (i) =>
                '${i.botId}:${i.path} ${i.kind.value} ${i.size}B ${i.origin.value}',
          )
          .join('; '),
    );
    final images = await client.listLibrary(
      kind: api.LibraryKind.image,
      bot: 'default',
    );
    log('GET /library?kind=image&bot=default', '${images.length}');
    if (libraryReply != null) {
      final reply = items.firstWhere((i) => i.path == libraryReply);
      log(
        'library reply',
        '${reply.origin.value} chat=${reply.sessionTitle} ${reply.mimeType}',
      );
      expect(reply.origin.value, 'reply');
      expect(reply.sessionId, isNotNull);
      expect(reply.kind.value, 'document');
    }
    if (libraryFile == null) return;
    final item = items.firstWhere((i) => i.path == libraryFile);
    expect(item.kind.value, 'image');
    await client.deleteLibraryFile(id: item.botId, path: item.path);
    final after = await client.listLibrary();
    log(
      'DELETE /bots/${item.botId}/library',
      'gone=${!after.any((i) => i.path == libraryFile)}',
    );
    expect(after.any((i) => i.path == libraryFile), isFalse);
  });

  test(
    'webhooks: turn on, add, switch off, remove',
    timeout: const Timeout(Duration(minutes: 4)),
    () async {
      var hooks = await client.getWebhooks();
      log(
        'GET /webhooks',
        'enabled=${hooks.enabled} port=${hooks.listenerPort} public=${hooks.publicBaseUrl} routes=${hooks.subscriptions.length} runs=${hooks.runs.length}',
      );
      if (!hooks.enabled) {
        final on = await client.enableWebhooks();
        log('POST /webhooks/enable', 'restart=${on.restartRequired}');
        hooks = await client.getWebhooks();
        expect(hooks.enabled, isTrue);
      }
      final created = await client.createWebhook(
        body: const api.WebhookCreate(
          name: 'm2-live-hook',
          prompt: 'Say what arrived: {msg}',
        ),
      );
      log(
        'POST /webhooks',
        '${created.webhook.name} path=${created.webhook.path} url=${created.webhook.url} secret=${created.secret.length} chars',
      );
      expect(created.secret, isNotEmpty);
      if (container != null && deliver != null) {
        final r = await Process.run('docker', [
          'exec', '-u', '10000', container!, '/opt/hermes/.venv/bin/python', //
          deliver!, 'm2-live-hook', created.secret,
        ]);
        log('delivery', '${r.stdout}'.trim());
        // With the listener newly on, Hermes restarts its gateway once the
        // delivery's run has drained (even when it said no restart was
        // needed): wait that out before reading the run back.
        await waitOutRestart();
        for (var i = 0; i < 20; i++) {
          hooks = await client.getWebhooks();
          if (hooks.runs.any((r) => r.route == 'm2-live-hook')) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        final run = hooks.runs.firstWhere((r) => r.route == 'm2-live-hook');
        log('webhook run', '${run.botId} ${run.startedAt} "${run.preview}"');
        expect(
          hooks.subscriptions
              .firstWhere((s) => s.name == 'm2-live-hook')
              .lastRunAt,
          run.startedAt,
        );
      }
      final off = await client.setWebhookEnabled(
        name: 'm2-live-hook',
        body: const api.SetWebhookEnabledRequest(enabled: false),
      );
      expect(off.enabled, isFalse);
      hooks = await client.getWebhooks();
      expect(
        hooks.subscriptions.firstWhere((s) => s.name == 'm2-live-hook').enabled,
        isFalse,
      );
      await client.deleteWebhook(name: 'm2-live-hook');
      hooks = await client.getWebhooks();
      log(
        'DELETE /webhooks/m2-live-hook',
        'routes left ${hooks.subscriptions.length}',
      );
      expect(hooks.subscriptions.any((s) => s.name == 'm2-live-hook'), isFalse);
    },
  );

  test('usage: every bot, one bot', () async {
    final u = await client.getUsage(days: 7);
    log(
      'GET /usage?days=7',
      'bots=${u.bots.map((b) => '${b.botId}:${b.available}')} tokens=${u.totals.inputTokens}+${u.totals.outputTokens} cost=${u.totals.costUsd} models=${u.models.length}',
    );
    expect(u.bots.map((b) => b.botId), containsAll(['default', second]));
    final one = await client.getUsage(bot: second);
    expect(one.bots.single.botId, second);
  });
}

/// Waits up to 40 s for Hermes's gateway to go down for a restart, then until
/// it reads running three times in a row. Returns at once after 40 s if no
/// restart came.
Future<void> waitOutRestart() async {
  final status = Dio(BaseOptions(baseUrl: address));
  Future<bool> running() async {
    try {
      final r = await status.get<Map<String, dynamic>>('/api/status');
      return r.data?['gateway_state'] == 'running';
    } on DioException {
      return false;
    }
  }

  final watch = Stopwatch()..start();
  var wentDown = false;
  while (watch.elapsed < const Duration(seconds: 40)) {
    if (!await running()) {
      wentDown = true;
      break;
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  if (!wentDown) {
    log('restart', 'none within 40 s');
    return;
  }
  var ok = 0;
  while (ok < 3 && watch.elapsed < const Duration(minutes: 2)) {
    ok = await running() ? ok + 1 : 0;
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  log('restart', 'gateway back after ${watch.elapsed.inSeconds} s');
}
