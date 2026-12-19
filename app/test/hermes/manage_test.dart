import 'dart:convert';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/hermes/backend/machine/config_mask.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hermes.dart';
import 'support/fake_hermes_manage.dart';

/// The bot, appearance, model, key and machine calls, answered from a fake
/// Hermes. No testWidgets: the handlers use a real socket.
void main() {
  late FakeHermesServer server;
  late FakeManage m;
  late HermesMachine machine;
  late Dio dio;

  Future<({int status, Object? body})> call(
    String method,
    String path, {
    Object? body,
    Map<String, Object?>? query,
  }) async {
    final res = await dio.request<Object?>(
      path,
      data: body,
      queryParameters: query,
      options: Options(method: method, validateStatus: (_) => true),
    );
    return (status: res.statusCode!, body: res.data);
  }

  Future<Map<String, Object?>> ok(
    String method,
    String path, {
    Object? body,
    Map<String, Object?>? query,
    int status = 200,
  }) async {
    final r = await call(method, path, body: body, query: query);
    expect(r.status, status, reason: '$method $path: ${r.body}');
    return r.body is Map ? (r.body! as Map).cast() : {'list': r.body};
  }

  Future<String?> code(
    String method,
    String path, {
    Object? body,
    Map<String, Object?>? query,
  }) async {
    final r = await call(method, path, body: body, query: query);
    return r.body is Map ? (r.body! as Map)['code'] as String? : null;
  }

  Map<String, Object?> meta(String bot) =>
      ((m.h.profiles.firstWhere((p) => p['name'] == bot)['ui_meta'] as Map)
                      .cast<String, Object?>()['botbotbot']
                  as Map? ??
              {})
          .cast();

  setUp(() async {
    server = await FakeHermesServer.start();
    server.hermes.addProfile(
      'scout',
      displayName: 'Scout',
      botbotbot: {'color': '#7FB2F0', 'role': 'Research'},
    );
    m = FakeManage(server.hermes);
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
    dio = Dio(BaseOptions(baseUrl: server.address))
      ..httpClientAdapter = machine.adapter;
  });
  tearDown(() async {
    await machine.close();
    await server.close();
  });

  group('bots', () {
    test(
      'POST /bots: a profile with our settings, tools and plugins',
      () async {
        m.endpoints['default'] = [];
        await ok(
          'POST',
          '/models/endpoints',
          body: {
            'name': 'Mac',
            'baseUrl': 'http://10.0.0.2:8000/v1',
            'model': 'qwen',
            'apiKey': 'sk-local-key-1234567890',
          },
        );
        final b = await ok(
          'POST',
          '/bots',
          status: 201,
          body: {
            'id': 'Writer',
            'displayName': 'Writer',
            'color': '#112233',
            'role': 'Drafts',
            'toolsets': ['web', 'memory'],
            'messageOtherBots': false,
          },
        );
        final bot = Bot.fromJson(b);
        expect(bot.id, 'writer');
        expect(bot.displayName, 'Writer');
        expect(bot.color, '#112233');
        expect(bot.role, 'Drafts');
        expect(meta('writer')['avatarSeed'], isNotEmpty);
        final row = m.h.profiles.firstWhere((p) => p['name'] == 'writer');
        expect((row['ui_meta']! as Map)['hermes-bots'], {'title': 'Writer'});
        final agent = m.configs['writer']!['agent']! as Map;
        expect(agent['disabled_toolsets'], ['browser', 'file', 'terminal']);
        expect(agent['bot_mode_protocol'], false);
        // The plugins, copied from the main bot without their tests.
        const home = '/opt/data/profiles/writer/plugins';
        expect(m.files.containsKey('$home/botbotbot/plugin.yaml'), isTrue);
        expect(m.files.containsKey('$home/botbotbot/tests/test_x.py'), isFalse);
        expect(
          m.files.containsKey(
            '$home/hermes-mobile-app-connector/connector/__init__.py',
          ),
          isTrue,
        );
        expect((m.configs['writer']!['plugins']! as Map)['enabled'], [
          'hermes-mobile-app-connector',
          'botbotbot',
        ]);
        expect(m.activated.map((a) => a.name), [
          'hermes-mobile-app-connector',
          'botbotbot',
        ]);
        expect(m.activated.first.home, '/opt/data/profiles/writer');
        // The machine's model server, with its key.
        expect(m.endpoints['writer']!.single['id'], 'mac');
        expect(m.env['writer']!['MAC_API_KEY'], 'sk-local-key-1234567890');

        final bots = await call('GET', '/bots');
        expect(
          [for (final x in bots.body! as List) (x as Map)['id']],
          ['default', 'scout', 'writer'],
        );
      },
    );

    test('POST /bots refusals', () async {
      expect(
        await code('POST', '/bots', body: {'id': 'scout', 'displayName': 'X'}),
        'bot_exists',
      );
      expect(
        await code(
          'POST',
          '/bots',
          body: {'id': 'default', 'displayName': 'X'},
        ),
        'validation_failed',
      );
      expect(
        await code(
          'POST',
          '/bots',
          body: {'id': 'x1', 'displayName': 'X', 'cloneFrom': 'nobody'},
        ),
        'bot_not_found',
      );
      (m.configs['default']!['gateway']! as Map)['multiplex_profiles'] = false;
      expect(
        await code('POST', '/bots', body: {'id': 'x2', 'displayName': 'X'}),
        'hermes_single_profile',
      );
    });

    test('duplicate, rename, hide and delete', () async {
      m.souls['scout'] = 'You research.';
      final copy = Bot.fromJson(
        await ok(
          'POST',
          '/bots/scout/duplicate',
          status: 201,
          body: {'id': 'scout-2', 'displayName': 'Scout 2'},
        ),
      );
      expect(copy.role, 'Research');
      expect(copy.color, '#7FB2F0');
      expect(m.souls['scout-2'], 'You research.');
      // A clone has the plugins already (Hermes copies them).
      expect(m.activated.map((a) => a.name).toSet(), {
        'hermes-mobile-app-connector',
        'botbotbot',
      });

      final renamed = Bot.fromJson(
        await ok(
          'PATCH',
          '/bots/scout-2',
          body: {'displayName': 'Finder', 'role': null},
        ),
      );
      expect(renamed.displayName, 'Finder');
      expect(renamed.role, isNull);
      expect((m.h.profiles.last['ui_meta']! as Map)['hermes-bots'], {
        'title': 'Finder',
      });

      await ok('PATCH', '/bots/scout-2', body: {'hidden': true});
      final visible = await call('GET', '/bots');
      expect((visible.body! as List).length, 2);

      expect((await call('DELETE', '/bots/scout-2')).status, 204);
      expect(m.h.profiles.any((p) => p['name'] == 'scout-2'), isFalse);
      expect(await code('DELETE', '/bots/default'), 'bot_is_default');
      expect(await code('DELETE', '/bots/scout-2'), 'bot_not_found');
    });

    test('ui_meta writes retry on a revision conflict', () async {
      var first = true;
      final configure = m.h.methods['profiles.configure']!;
      m.h.methods['profiles.configure'] = (p) {
        if (first) {
          first = false;
          // Someone else wrote meanwhile.
          final row = m.h.profiles.firstWhere((x) => x['name'] == 'scout');
          row['ui_meta_revisions'] = {'botbotbot': 7};
        }
        return configure(p);
      };
      await ok('PATCH', '/bots/scout', body: {'color': '#000000'});
      expect(meta('scout')['color'], '#000000');
    });

    test('setup: model, tools, counts', () async {
      m.memories['scout'] = [
        {'source': 'memory', 'title': 'a', 'body': 'b', 'fingerprint': 'f1'},
      ];
      var s = BotSetup.fromJson(await ok('GET', '/bots/scout/setup'));
      expect(s.model.model, 'fake-model');
      expect(s.model.followsDefault, isTrue);
      expect(s.counts.threads, 3);
      expect(s.counts.memories, 1);
      expect(s.skillsOn, 1);
      s = BotSetup.fromJson(
        await ok(
          'PATCH',
          '/bots/scout/setup',
          body: {
            'description': 'Finds things',
            'model': 'other',
            'modelProvider': 'openrouter',
            'toolsets': ['web'],
          },
        ),
      );
      expect(s.description, 'Finds things');
      expect(s.model.model, 'other');
      expect(s.model.followsDefault, isFalse);
      expect(
        [
          for (final t in s.toolsets)
            if (t.enabled) t.name,
        ],
        ['web'],
      );
      s = BotSetup.fromJson(
        await ok('PATCH', '/bots/scout/setup', body: {'model': null}),
      );
      expect(s.model.followsDefault, isTrue);
    });

    test('persona and memories', () async {
      await ok('PUT', '/bots/scout/persona', body: {'content': 'Be brief.'});
      expect((await ok('GET', '/bots/scout/persona'))['content'], 'Be brief.');
      m.memories['scout'] = [
        {'source': 'memory', 'title': 't', 'body': 'old', 'fingerprint': 'ab'},
        {'source': 'profile', 'title': 'u', 'body': 'user', 'timestamp': 1e9},
      ];
      final list = (await ok('GET', '/bots/scout/memories'))['list']! as List;
      expect(list.length, 2);
      final first = (list.first as Map).cast<String, Object?>();
      expect(first['id'], 'memory:memory:0:ab');
      expect((list[1] as Map)['about'], 'user');
      expect(
        (await call(
          'PUT',
          '/bots/scout/memories',
          body: {'id': first['id'], 'content': 'new'},
        )).status,
        204,
      );
      expect(m.memories['scout']!.first['body'], 'new');
      expect(
        (await call(
          'DELETE',
          '/bots/scout/memories',
          query: {'memoryId': 'memory:profile:1:'},
        )).status,
        204,
      );
      expect(m.memories['scout']!.length, 1);
      expect(
        await code(
          'PUT',
          '/bots/scout/memories',
          body: {'id': 'nope', 'content': 'x'},
        ),
        'validation_failed',
      );
    });
  });

  group('appearance', () {
    Future<String> upload(List<int> bytes) async {
      final res = await dio.post<Object?>(
        '/bots/scout/images',
        data: Stream.value(bytes),
        options: Options(
          contentType: 'application/octet-stream',
          headers: {Headers.contentLengthHeader: bytes.length},
        ),
      );
      expect(res.statusCode, 201);
      return (res.data! as Map)['id'] as String;
    }

    test('photo background and picture, stored on Hermes', () async {
      final id = await upload(tinyPng);
      expect(id, crypto.sha256.convert(tinyPng).toString().substring(0, 32));
      final file = '/opt/data/profiles/scout/botbotbot/images/$id.png';
      expect(m.files[file], tinyPng);

      var a = BotAppearance.fromJson(
        await ok(
          'PUT',
          '/bots/scout/appearance',
          body: {
            'background': {'kind': 'photo', 'imageId': id, 'dim': 0.5},
          },
        ),
      );
      expect(a.background.kind.value, 'photo');
      expect(a.background.imageId, id);
      final img = await dio.get<List<int>>(
        '/bots/scout/images/$id',
        options: Options(responseType: ResponseType.bytes),
      );
      expect(img.data, tinyPng);

      // The same photo as the picture: Hermes's avatar.
      a = BotAppearance.fromJson(
        await ok(
          'PUT',
          '/bots/scout/appearance',
          body: {
            'avatar': {'kind': 'photo', 'imageId': id, 'seed': 's1'},
          },
        ),
      );
      expect(a.avatar.kind.value, 'photo');
      expect(m.h.avatars['scout'], startsWith('data:image/png;base64,'));
      // Still the background, so the file stays.
      expect(m.files.containsKey(file), isTrue);

      // Background off: the file goes; the picture stays.
      await ok(
        'PUT',
        '/bots/scout/appearance',
        body: {
          'background': {'kind': 'none'},
        },
      );
      expect(m.files.containsKey(file), isFalse);
      final still = await dio.get<List<int>>(
        '/bots/scout/images/$id',
        options: Options(responseType: ResponseType.bytes),
      );
      expect(still.data, tinyPng);

      a = BotAppearance.fromJson(
        await ok(
          'PUT',
          '/bots/scout/appearance',
          body: {
            'avatar': {'kind': 'generated', 'seed': 's2'},
          },
        ),
      );
      expect(a.avatar.kind.value, 'generated');
      expect(m.h.avatars.containsKey('scout'), isFalse);
      expect(meta('scout')['avatarSeed'], 's2');
    });

    test('a side chat background, and refusals', () async {
      final id = await upload(tinyPng);
      var a = BotAppearance.fromJson(
        await ok(
          'PUT',
          '/bots/scout/appearance/chats/s1',
          body: {'kind': 'photo', 'imageId': id},
        ),
      );
      expect(a.chats.single.sessionId, 's1');
      a = BotAppearance.fromJson(
        await ok('DELETE', '/bots/scout/appearance/chats/s1'),
      );
      expect(a.chats, isEmpty);
      expect(
        await code(
          'PUT',
          '/bots/scout/appearance',
          body: {
            'background': {'kind': 'photo', 'imageId': '0' * 32},
          },
        ),
        'image_not_found',
      );
      final bad = await dio.post<Object?>(
        '/bots/scout/images',
        data: Stream.value(utf8.encode('not an image')),
        options: Options(
          contentType: 'application/octet-stream',
          headers: {Headers.contentLengthHeader: 12},
          validateStatus: (_) => true,
        ),
      );
      expect(bad.statusCode, 415);
    });
  });

  group('models and keys', () {
    test('GET /models: providers by kind, bots on another model', () async {
      m.h.profiles.firstWhere((p) => p['name'] == 'scout')
        ..['model'] = 'deepseek-chat'
        ..['provider'] = 'deepseek';
      final models = Models.fromJson(await ok('GET', '/models'));
      expect(models.default2.model, 'fake-model');
      expect(models.default2.bots, ['default']);
      final byId = {for (final p in models.providers) p.id: p};
      expect(byId['openrouter']!.status.value, 'not_set_up');
      expect(byId['nous']!.status.value, 'not_signed_in');
      expect(byId['deepseek']!.status.value, 'key_saved');
      expect(byId.containsKey('mistral'), isFalse);
      expect(models.botsOnOtherModel.single.botId, 'scout');
      expect(models.scheduled.mode.value, 'default');
    });

    test('keys: set on every bot, listed without values', () async {
      await ok(
        'PUT',
        '/keys/OPENROUTER_API_KEY',
        body: {'value': ' sk-or-1234567890 '},
      );
      expect(m.env['default']!['OPENROUTER_API_KEY'], 'sk-or-1234567890');
      expect(m.env['scout']!['OPENROUTER_API_KEY'], 'sk-or-1234567890');
      final keys = (await ok('GET', '/keys'))['list']! as List;
      final names = [for (final k in keys) (k as Map)['name']];
      expect(names.first, 'OPENROUTER_API_KEY');
      expect(names, isNot(contains('API_SERVER_KEY')));
      expect(names, isNot(contains('HERMES_DASHBOARD_TOKEN')));
      expect(names, isNot(contains('LOG_LEVEL')));
      expect(jsonEncode(keys), isNot(contains('sk-or')));
      for (final k in keys) {
        KeyStatus.fromJson((k as Map).cast());
      }
      final models = Models.fromJson(await ok('GET', '/models'));
      expect(
        models.providers.firstWhere((p) => p.id == 'openrouter').status.value,
        'key_saved',
      );
      expect((await call('DELETE', '/keys/OPENROUTER_API_KEY')).status, 204);
      expect(m.env['scout']!.containsKey('OPENROUTER_API_KEY'), isFalse);
      expect(
        await code('PUT', '/keys/API_SERVER_KEY', body: {'value': 'x'}),
        'validation_failed',
      );
    });

    test('default and scheduled model, on the bots that follow', () async {
      m.h.profiles.firstWhere((p) => p['name'] == 'scout')
        ..['model'] = 'fake-model'
        ..['provider'] = 'custom';
      final models = Models.fromJson(
        await ok(
          'PUT',
          '/models/default',
          body: {'provider': 'openrouter', 'model': 'openrouter/auto'},
        ),
      );
      expect(models.default2.model, 'openrouter/auto');
      expect(
        m.h.profiles.firstWhere((p) => p['name'] == 'scout')['model'],
        'openrouter/auto',
      );
      final pinned = Models.fromJson(
        await ok(
          'PUT',
          '/models/scheduled',
          body: {'mode': 'pinned', 'provider': 'openrouter', 'model': 'cheap'},
        ),
      );
      expect(pinned.scheduled.mode.value, 'pinned');
      expect((m.configs['scout']!['cron']! as Map)['model'], 'cheap');
    });

    test('provider sign-in: start and poll', () async {
      final s = await ok('POST', '/models/providers/nous/sign-in', status: 201);
      expect(s['userCode'], 'ABCD-1234');
      expect(s['pollInterval'], 2);
      var p = await ok('GET', '/models/providers/nous/sign-in/sess-1234');
      expect(p['status'], 'pending');
      m.signInApproved = true;
      p = await ok('GET', '/models/providers/nous/sign-in/sess-1234');
      expect(p['status'], 'approved');
      expect(
        await code('POST', '/models/providers/openai/sign-in'),
        'provider_not_found',
      );
    });

    test('model servers: add, test, refuse while used, delete', () async {
      final saved = ModelEndpoint.fromJson(
        await ok(
          'POST',
          '/models/endpoints',
          body: {
            'name': 'My Mac',
            'baseUrl': 'http://10.0.0.2:8000/v1/',
            'model': 'qwen',
            'apiKey': 'sk-mac-123456789',
          },
        ),
      );
      expect(saved.id, 'my-mac');
      expect(saved.baseUrl, 'http://10.0.0.2:8000/v1');
      expect(saved.bots, ['default', 'scout']);
      expect(saved.hasApiKey, isTrue);
      expect(m.env['scout']!['MY_MAC_API_KEY'], 'sk-mac-123456789');

      // Changing it keeps the key ("<kept on the machine>").
      await ok(
        'POST',
        '/models/endpoints',
        body: {
          'id': 'my-mac',
          'name': 'My Mac',
          'baseUrl': 'http://10.0.0.3:8000/v1',
          'model': 'qwen',
          'apiKey': '<kept on the machine>',
        },
      );
      expect(m.env['scout']!['MY_MAC_API_KEY'], 'sk-mac-123456789');

      final loop = await ok(
        'POST',
        '/models/endpoints/test',
        body: {'baseUrl': 'http://localhost:11434'},
      );
      expect(loop['problem'], 'loopback');
      final good = await ok(
        'POST',
        '/models/endpoints/test',
        body: {'baseUrl': 'http://10.0.0.3:8000', 'id': 'my-mac'},
      );
      expect(good['ok'], isTrue);
      expect(good['baseUrl'], 'http://10.0.0.3:8000/v1');

      await ok(
        'POST',
        '/models/endpoints',
        body: {
          'id': 'my-mac',
          'name': 'My Mac',
          'baseUrl': 'http://10.0.0.3:8000/v1',
          'model': 'qwen',
          'makeDefault': true,
        },
      );
      expect(
        await code('DELETE', '/models/endpoints/my-mac'),
        'endpoint_in_use',
      );
      await ok(
        'PUT',
        '/models/default',
        body: {'provider': 'openrouter', 'model': 'x'},
      );
      expect((await call('DELETE', '/models/endpoints/my-mac')).status, 204);
      expect(m.endpoints['scout'], isEmpty);
      expect(
        await code('DELETE', '/models/endpoints/my-mac'),
        'endpoint_not_found',
      );
    });

    test('routing and fallbacks, edited in the raw file', () async {
      m.raw['scout'] =
          'model: x\nfallback_providers:\n'
          '  - provider: mine\n    model: m1\n    base_url: http://h/v1\n'
          '    key_env: MINE_KEY\nfallback_model: {provider: a, model: b}\n';
      m.configs['scout'] = {'model': 'x'};
      var r = await ok(
        'PUT',
        '/models/fallbacks',
        body: {
          'fallbacks': [
            {'provider': 'openrouter', 'model': 'a'},
            {'provider': 'mine', 'model': 'm1'},
          ],
          'bots': ['scout'],
        },
      );
      expect(r['restartRequired'], isFalse);
      final fb = m.configs['scout']!['fallback_providers']! as List;
      expect(fb.length, 2);
      expect((fb[1] as Map)['base_url'], 'http://h/v1');
      expect(m.configs['scout']!.containsKey('fallback_model'), isFalse);

      r = await ok(
        'PUT',
        '/models/routing',
        body: {
          'sort': 'price',
          'only': ['a', 'b'],
          'denyDataCollection': true,
        },
      );
      expect(r['restartRequired'], isTrue);
      final routing = ModelRouting.fromJson(
        await ok('GET', '/models/routing', query: {'bot': 'scout'}),
      );
      expect(routing.routing.sort, 'price');
      expect(routing.routing.only, ['a', 'b']);
      expect(routing.routing.denyDataCollection, isTrue);
      expect(routing.fallbacks.map((f) => f.custom), [false, true]);

      await ok(
        'PUT',
        '/models/routing',
        body: {'sort': '', 'only': <String>[], 'denyDataCollection': false},
      );
      expect(m.configs['default']!.containsKey('provider_routing'), isFalse);
      await ok('PUT', '/models/fallbacks', body: {'fallbacks': <Object?>[]});
      expect(m.configs['scout']!.containsKey('fallback_providers'), isFalse);
      expect(
        await code(
          'PUT',
          '/models/routing',
          body: {
            'sort': 'price',
            'bots': ['nobody'],
          },
        ),
        'bot_not_found',
      );
    });
  });

  group('machine', () {
    test('restart, scheduler off and on, health check, logs', () async {
      m.h.cronJobs = [
        {'id': 'j1', 'enabled': true, 'state': 'scheduled', 'profile': 'scout'},
        {
          'id': 'j2',
          'enabled': false,
          'state': 'paused',
          'is_default_profile': true,
        },
      ];
      final accepted = await ok(
        'POST',
        '/machine/gateway/restart',
        status: 202,
      );
      expect(accepted['accepted'], isTrue);
      expect(m.restarts, 1);

      var s = await ok('PUT', '/machine/scheduler', body: {'enabled': false});
      expect(s['enabled'], isFalse);
      expect(s['activeJobs'], 0);
      expect(meta('default')['schedulerPaused'], [
        {'bot': 'scout', 'job': 'j1'},
      ]);
      s = await ok('PUT', '/machine/scheduler', body: {'enabled': true});
      expect(s['enabled'], isTrue);
      expect(s['activeJobs'], 1);
      // The task the user paused stays paused.
      expect((m.h.cronJobs[1] as Map)['state'], 'paused');

      final h = await ok('POST', '/machine/health-check', status: 202);
      expect(h['running'], isTrue);
      var machineJson = Machine.fromJson(await ok('GET', '/machine'));
      expect(machineJson.health.running, isTrue);
      m.doctorRunning = false;
      machineJson = Machine.fromJson(await ok('GET', '/machine'));
      expect(machineJson.health.running, isFalse);
      expect(machineJson.health.passed, isFalse);
      expect(machineJson.health.issues, [
        'The gateway is not running',
        'No model is set',
      ]);
      expect(machineJson.bots, 2);

      final logs = await ok(
        'GET',
        '/machine/logs',
        query: {'file': 'errors', 'lines': 50},
      );
      final lines = logs['lines']! as List;
      expect(lines.first, 'INFO started');
      expect(jsonEncode(lines), isNot(contains('sk-abcdefgh')));
      expect(jsonEncode(lines), isNot(contains('abcdefghijklmnop')));
      expect(
        await code('GET', '/machine/logs', query: {'file': 'secrets'}),
        'validation_failed',
      );
    });

    test('config file: masked, restored, revisions kept', () async {
      m.raw['default'] =
          'model: x\nproviders:\n  mine:\n    api_key: sk-secret-abcdef123456\n'
          '    key_env: MINE_KEY\n    base_url: http://h/v1\n';
      m.configIssues = [
        {'severity': 'warning', 'message': 'odd', 'hint': null},
      ];
      final f = ConfigFile.fromJson(await ok('GET', '/config-file'));
      expect(f.maskedSecrets, 1);
      expect(f.yaml, isNot(contains('sk-secret')));
      expect(f.yaml, contains('<kept on the machine>'));
      expect(f.yaml, contains('key_env: MINE_KEY'));
      expect(f.issues.single.message, 'odd');

      final saved = ConfigFileSaved.fromJson(
        await ok(
          'PUT',
          '/config-file',
          body: {
            'yaml': f.yaml.replaceFirst('model: x', 'model: y'),
            'restartGateway': true,
          },
        ),
      );
      expect(saved.restarted, isTrue);
      expect(m.restarts, 1);
      expect(m.raw['default'], contains('sk-secret-abcdef123456'));
      expect(m.raw['default'], contains('model: y'));

      final revs = (await ok('GET', '/config-file/revisions'))['list']! as List;
      expect(revs.length, 1);
      final rid = (revs.single as Map)['id']! as int;
      final rev = await ok('GET', '/config-file/revisions/$rid');
      expect(rev['bot'], 'default');
      expect(rev['yaml'], contains('model: x'));
      expect(rev['yaml'], isNot(contains('sk-secret')));
      expect(
        await code('GET', '/config-file/revisions/12345'),
        'revision_not_found',
      );

      expect(
        await code(
          'PUT',
          '/config-file',
          body: {'yaml': 'other: <kept on the machine>\n'},
        ),
        'secret_placeholder_moved',
      );
      expect(
        await code('PUT', '/config-file', body: {'yaml': 'a: [b'}),
        'invalid_yaml',
      );
    });

    test('health', () async {
      expect((await ok('GET', '/healthz'))['status'], 'ok');
      final s = ServiceStatus.fromJson(await ok('GET', '/health'));
      expect(s.status.value, 'ok');
      expect(s.hermesReachable, isTrue);
      expect(s.hermesVersionChecked, isTrue);
    });
  });

  group('Your Hermes', () {
    test('the connection from the phone, with the bots and fixes', () async {
      final c = HermesConnection.fromJson(
        await ok('GET', '/hermes/connection'),
      );
      expect(c.mode.value, 'remote');
      expect(c.webUrl, server.address);
      expect(c.signIn!.signedIn, isTrue);
      expect(c.signIn!.kind.value, 'password');
      expect(c.signIn!.user, 'Admin');
      expect(c.checks.map((x) => x.id.value), [
        'reachable',
        'web_access',
        'signed_in',
        'version',
        'approvals',
        'other_bots',
      ]);
      expect(c.checks.every((x) => x.status.value == 'ok'), isTrue);
      expect(c.consents, isEmpty);
      final bots = {for (final b in c.bots) b.id: b};
      expect(bots['default']!.ready, isTrue);
      expect(bots['scout']!.ready, isFalse);
      expect(
        bots['scout']!.problem,
        contains('hermes -p scout plugins install'),
      );

      expect(
        await code(
          'POST',
          '/hermes/connection/fixes/approvals',
          body: {'confirm': false},
        ),
        'confirm_required',
      );
      (m.configs['default']!['approvals']! as Map)['mode'] = 'off';
      await ok(
        'POST',
        '/hermes/connection/fixes/approvals',
        body: {'confirm': true},
      );
      expect((m.configs['default']!['approvals']! as Map)['mode'], 'manual');
      final mux = await ok(
        'POST',
        '/hermes/connection/fixes/multiplex',
        body: {'confirm': true},
      );
      expect(mux['restarting'], isTrue);
      expect(m.restarts, 1);
      expect(
        await code(
          'POST',
          '/hermes/connection/fixes/api_server',
          body: {'confirm': true},
        ),
        'not_needed',
      );
    });

    test('sign-out ends the sign-in and forgets it', () async {
      expect(server.hermes.sessions, isNotEmpty);
      expect((await call('DELETE', '/hermes/connection/sign-in')).status, 204);
      expect(server.hermes.sessions, isEmpty);
      expect(await machine.credentials.read(), isNull);
    });
  });

  group('config masking', () {
    test('masks keys and key-looking values, not references', () {
      const text =
          'a:\n  api_key: abc123\n  key_env: X_KEY\n  token: \${T}\n'
          'list:\n  - sk-abcdefghijkl\n  - plain\n';
      final masked = maskConfig(text);
      expect(masked.masked, 2);
      expect(masked.yaml, contains('key_env: X_KEY'));
      expect(masked.yaml, contains(r'token: ${T}'));
      expect(masked.yaml, isNot(contains('abc123')));
      expect(restoreSecrets(masked.yaml, text), text);
    });

    test('a broken file is masked line by line', () {
      final masked = maskConfig('a: [\npassword: hunter22\n');
      expect(masked.masked, 1);
      expect(masked.yaml, isNot(contains('hunter22')));
    });
  });
}
