// Live smoke test of the bot, appearance, model, key and machine calls
// against a real Hermes (Web Access with sign-in on, the connector and the
// botbotbot plugin on the main bot). Not part of `flutter test`. Run from
// app/:
//
//   HERMES_URL=http://127.0.0.1:45120 HERMES_USER=admin HERMES_PASSWORD=... \
//   SMOKE_MODEL_URL=http://m1-fake:8080/v1 \
//     flutter test tool/hermes_live/bots_models_live_test.dart
//
// It makes a bot (and checks it got the plugins), clones, renames and
// deletes it; sets and reads a picture and a photo background; lists the
// models, tests and adds a model server, makes it the default and back;
// sets and removes a key; restarts the gateway; switches the scheduler off
// and on; runs the health check; reads logs and config.yaml, saves a change
// and puts it back. It leaves the machine as it found it.
import 'dart:convert';
import 'dart:io';

import 'package:botbotbot/hermes/auth/hermes_sign_in.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

final _env = Platform.environment;
final address = _env['HERMES_URL'] ?? 'http://127.0.0.1:45120';
final user = _env['HERMES_USER'] ?? 'admin';
final password = _env['HERMES_PASSWORD'] ?? '';
final modelUrl = _env['SMOKE_MODEL_URL'] ?? 'http://m1-fake:8080/v1';

void log(String step, Object? what) => stdout.writeln('[$step] $what');

/// A 1x1 PNG, and a 2x1 one.
final png1 = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);
final png2 = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAADklEQVR4nGP4z8DwHwQBEPgD'
  '/U6VwW8AAAAASUVORK5CYII=',
);

/// Until Hermes answers again (after a gateway restart).
Future<void> waitForHermes() async {
  final plain = Dio(
    BaseOptions(
      baseUrl: address,
      validateStatus: (_) => true,
      connectTimeout: const Duration(seconds: 2),
    ),
  );
  await Future<void>.delayed(const Duration(seconds: 3));
  for (var i = 0; i < 60; i++) {
    try {
      final r = await plain.get<Object?>('/api/status');
      if (r.statusCode == 200) {
        log('wait', 'Hermes is back after ${i * 2 + 3} s');
        await Future<void>.delayed(const Duration(seconds: 3));
        return;
      }
    } on DioException {
      // Not yet.
    }
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  fail('Hermes did not come back');
}

void main() {
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});

  test('live: bots, appearance, models, keys, machine', () async {
    final signIn = HermesSignIn(address);
    final machine = HermesMachine(address: address);
    await machine.credentials.write(
      await signIn.withPassword(username: user, password: password),
    );
    final dio = Dio(BaseOptions(baseUrl: address))
      ..httpClientAdapter = machine.adapter;

    Future<Object?> call(
      String method,
      String path, {
      Object? body,
      Map<String, Object?>? query,
      int expect = 200,
    }) async {
      final res = await dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method, validateStatus: (_) => true),
      );
      if (res.statusCode != expect) {
        fail('$method $path answered ${res.statusCode}: ${res.data}');
      }
      return res.data;
    }

    Map<String, Object?> asMap(Object? v) => (v! as Map).cast();

    Future<String> upload(String bot, List<int> bytes) async {
      final res = await dio.post<Object?>(
        '/bots/$bot/images',
        data: Stream.value(bytes),
        options: Options(
          contentType: 'application/octet-stream',
          headers: {Headers.contentLengthHeader: bytes.length},
        ),
      );
      return asMap(res.data)['id']! as String;
    }

    Future<List<int>> image(String bot, String id) async {
      final res = await dio.get<List<int>>(
        '/bots/$bot/images/$id',
        options: Options(responseType: ResponseType.bytes),
      );
      return res.data!;
    }

    // Leftovers from a failed run.
    for (final id in ['m1smoke', 'm1smoke-copy']) {
      await dio.delete<Object?>(
        '/bots/$id',
        options: Options(validateStatus: (_) => true),
      );
    }

    // --- bots ---
    final made = api.Bot.fromJson(
      asMap(
        await call(
          'POST',
          '/bots',
          expect: 201,
          body: {
            'id': 'm1smoke',
            'displayName': 'Smoke',
            'role': 'Testing',
            'toolsets': ['web', 'memory'],
          },
        ),
      ),
    );
    log('POST /bots', '${made.id} "${made.displayName}" ${made.color}');
    expect(made.displayName, 'Smoke');
    var conn = api.HermesConnection.fromJson(
      asMap(await call('GET', '/hermes/connection')),
    );
    for (final b in conn.bots) {
      log('GET /hermes/connection', '${b.id} ready=${b.ready} ${b.problem}');
    }
    log('GET /hermes/connection', [
      for (final c in conn.checks) '${c.id.value}=${c.status.value}',
    ]);
    expect(conn.bots.firstWhere((b) => b.id == 'm1smoke').ready, isTrue);

    final setup = api.BotSetup.fromJson(
      asMap(await call('GET', '/bots/m1smoke/setup')),
    );
    log('GET /bots/m1smoke/setup', [
      for (final t in setup.toolsets) '${t.name}=${t.enabled}',
    ]);

    final copy = api.Bot.fromJson(
      asMap(
        await call(
          'POST',
          '/bots/m1smoke/duplicate',
          expect: 201,
          body: {'id': 'm1smoke-copy', 'displayName': 'Smoke copy'},
        ),
      ),
    );
    log('POST /bots/m1smoke/duplicate', '${copy.id} role=${copy.role}');
    expect(copy.role, 'Testing');
    final renamed = api.Bot.fromJson(
      asMap(
        await call(
          'PATCH',
          '/bots/m1smoke-copy',
          body: {'displayName': 'Smoke two'},
        ),
      ),
    );
    log('PATCH /bots/m1smoke-copy', renamed.displayName);
    expect(renamed.displayName, 'Smoke two');
    conn = api.HermesConnection.fromJson(
      asMap(await call('GET', '/hermes/connection')),
    );
    expect(conn.bots.firstWhere((b) => b.id == 'm1smoke-copy').ready, isTrue);

    await call('PUT', '/bots/m1smoke/persona', body: {'content': 'Be brief.'});
    final persona = asMap(await call('GET', '/bots/m1smoke/persona'));
    log('persona', persona['content']);
    expect(persona['content'], 'Be brief.');

    // --- appearance ---
    final picture = await upload('m1smoke', png1);
    final photo = await upload('m1smoke', png2);
    var look = api.BotAppearance.fromJson(
      asMap(
        await call(
          'PUT',
          '/bots/m1smoke/appearance',
          body: {
            'avatar': {'kind': 'photo', 'imageId': picture, 'seed': 'smoke'},
            'background': {'kind': 'photo', 'imageId': photo, 'dim': 0.4},
          },
        ),
      ),
    );
    log(
      'PUT appearance',
      'avatar=${look.avatar.kind.value}/${look.avatar.imageId} '
          'background=${look.background.kind.value}/${look.background.imageId}',
    );
    expect(await image('m1smoke', look.avatar.imageId!), png1);
    expect(await image('m1smoke', photo), png2);
    final listed = api.Bot.fromJson(
      (await call('GET', '/bots') as List)
          .cast<Map<String, Object?>>()
          .firstWhere((b) => b['id'] == 'm1smoke'),
    );
    expect(listed.appearance!.avatar.kind.value, 'photo');
    look = api.BotAppearance.fromJson(
      asMap(
        await call(
          'PUT',
          '/bots/m1smoke/appearance',
          body: {
            'avatar': {'kind': 'generated', 'seed': 'smoke2'},
          },
        ),
      ),
    );
    expect(look.avatar.kind.value, 'generated');

    // --- models ---
    var models = api.Models.fromJson(asMap(await call('GET', '/models')));
    final before = models.default2;
    log(
      'GET /models',
      'default ${before.provider}/${before.model}; '
          '${[for (final p in models.providers) '${p.id}:${p.status.value}']}',
    );
    final tested = asMap(
      await call('POST', '/models/endpoints/test', body: {'baseUrl': modelUrl}),
    );
    log('POST /models/endpoints/test', tested);
    final loop = asMap(
      await call(
        'POST',
        '/models/endpoints/test',
        body: {'baseUrl': 'http://localhost:9/v1'},
      ),
    );
    log('POST /models/endpoints/test (localhost)', loop['problem']);
    expect(loop['problem'], 'loopback');
    final saved = api.ModelEndpoint.fromJson(
      asMap(
        await call(
          'POST',
          '/models/endpoints',
          body: {
            'name': 'Smoke server',
            'baseUrl': modelUrl,
            'model': 'fake-model',
            'apiKey': 'smoke-key-0123456789',
          },
        ),
      ),
    );
    log('POST /models/endpoints', '${saved.id} bots=${saved.bots}');
    expect(saved.bots, containsAll(['default', 'm1smoke', 'm1smoke-copy']));
    // Hermes cannot go back to an inline `provider: custom` route (deploy's
    // MODEL_BASE_URL) by model name, so each bot's config.yaml is kept here
    // and saved back afterwards, the way the config editor does.
    final bots = [
      for (final b
          in await call('GET', '/bots', query: {'includeHidden': true}) as List)
        (b as Map)['id']! as String,
    ];
    final kept = {
      for (final b in bots)
        b: asMap(await call('GET', '/config-file', query: {'bot': b}))['yaml'],
    };
    models = api.Models.fromJson(
      asMap(
        await call(
          'PUT',
          '/models/default',
          body: {'provider': saved.id, 'model': 'fake-model'},
        ),
      ),
    );
    log(
      'PUT /models/default',
      '${models.default2.provider} ${models.default2.bots}',
    );
    expect(models.default2.provider, saved.id);
    for (final MapEntry(key: b, value: yaml) in kept.entries) {
      await call('PUT', '/config-file', body: {'bot': b, 'yaml': yaml});
    }
    models = api.Models.fromJson(asMap(await call('GET', '/models')));
    log(
      'default again',
      '${models.default2.provider}/${models.default2.model}',
    );
    expect(models.default2.provider, before.provider);
    await call('DELETE', '/models/endpoints/${saved.id}', expect: 204);
    final routing = asMap(await call('GET', '/models/routing'));
    log('GET /models/routing', routing);

    // --- keys ---
    await call(
      'PUT',
      '/keys/M1_SMOKE_API_KEY',
      body: {'value': 'smoke-secret-0123456789'},
    );
    var keys = (await call('GET', '/keys') as List)
        .cast<Map<Object?, Object?>>();
    final key = keys.firstWhere((k) => k['name'] == 'M1_SMOKE_API_KEY');
    log(
      'GET /keys',
      '${keys.length} keys; M1_SMOKE_API_KEY set=${key['isSet']}',
    );
    expect(key['isSet'], isTrue);
    expect(jsonEncode(keys), isNot(contains('smoke-secret')));
    await call('DELETE', '/keys/M1_SMOKE_API_KEY', expect: 204);
    keys = (await call('GET', '/keys') as List).cast<Map<Object?, Object?>>();
    expect(
      keys.where((k) => k['name'] == 'M1_SMOKE_API_KEY' && k['isSet'] == true),
      isEmpty,
    );

    // --- machine ---
    final restart = asMap(
      await call('POST', '/machine/gateway/restart', expect: 202),
    );
    log('POST /machine/gateway/restart', restart);
    // Web Access goes down with the gateway for a moment here.
    await waitForHermes();
    // A scheduled task of the bot's own (the Tasks screen is not here).
    final job =
        (await machine.rest.post(
              '/api/cron/jobs',
              bot: 'm1smoke',
              body: {
                'prompt': 'say hi',
                'schedule': 'every 6h',
                'name': 'smoke',
              },
            ))!
            as Map;
    final jobId = ((job['job'] as Map?) ?? job)['id'];
    log('task', jobId);
    var sched = asMap(
      await call('PUT', '/machine/scheduler', body: {'enabled': false}),
    );
    log('scheduler off', sched);
    expect(sched['enabled'], isFalse);
    expect(sched['activeJobs'], 0);
    sched = asMap(
      await call('PUT', '/machine/scheduler', body: {'enabled': true}),
    );
    log('scheduler on', sched);
    expect(sched['enabled'], isTrue);
    expect(sched['activeJobs'], 1);
    final health = asMap(
      await call('POST', '/machine/health-check', expect: 202),
    );
    log('POST /machine/health-check', health);
    for (var i = 0; i < 60; i++) {
      final m = api.Machine.fromJson(asMap(await call('GET', '/machine')));
      if (!m.health.running) {
        log(
          'GET /machine',
          'health passed=${m.health.passed} '
              'issues=${m.health.issues}; gateway=${m.gateway.state} '
              'bots=${m.bots}',
        );
        break;
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    final logs = asMap(
      await call('GET', '/machine/logs', query: {'file': 'agent', 'lines': 5}),
    );
    log('GET /machine/logs', '${(logs['lines']! as List).length} lines');
    log('GET /health', await call('GET', '/health'));

    final file = api.ConfigFile.fromJson(
      asMap(await call('GET', '/config-file', query: {'bot': 'm1smoke'})),
    );
    log(
      'GET /config-file',
      '${file.yaml.length} chars, ${file.maskedSecrets} masked, '
          '${file.issues.length} issues',
    );
    final changed = api.ConfigFileSaved.fromJson(
      asMap(
        await call(
          'PUT',
          '/config-file',
          body: {
            'bot': 'm1smoke',
            'yaml': '${file.yaml.trimRight()}\nm1_smoke: true\n',
          },
        ),
      ),
    );
    expect(changed.yaml, contains('m1_smoke'));
    final revisions = (await call(
      'GET',
      '/config-file/revisions',
      query: {'bot': 'm1smoke'},
    ) as List);
    log('GET /config-file/revisions', revisions);
    expect(revisions, isNotEmpty);
    final rid = (revisions.first as Map)['id'];
    final revision = asMap(await call('GET', '/config-file/revisions/$rid'));
    expect(revision['yaml'], isNot(contains('m1_smoke')));

    // --- clean up ---
    await call('DELETE', '/bots/m1smoke-copy', expect: 204);
    await call('DELETE', '/bots/m1smoke', expect: 204);
    final left = (await call(
      'GET',
      '/bots',
      query: {'includeHidden': true},
    ) as List).map((b) => (b as Map)['id']);
    log('GET /bots', left.toList());
    expect(left, isNot(contains('m1smoke')));
    await machine.signOut();
  }, timeout: const Timeout(Duration(minutes: 6)));
}
