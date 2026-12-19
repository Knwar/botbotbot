import 'dart:convert';
import 'dart:io';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:botbotbot/hermes/backend/contract_routes.g.dart';
import 'package:botbotbot/hermes/backend/handlers/bots_handler.dart';
import 'package:botbotbot/hermes/backend/hermes_backend.dart';
import 'package:botbotbot/hermes/backend/hermes_backend_adapter.dart';
import 'package:botbotbot/hermes/backend/hermes_route_table.dart';
import 'package:botbotbot/hermes/backend/moved_handlers.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/gen_hermes_routes.dart';
import 'support/fake_hermes.dart';

// No testWidgets here: the handlers use a real socket.
void main() {
  group('route table', () {
    final table = HermesRouteTable(contractRoutes);

    test('matches templates and gives the parameters', () {
      final found = table.lookup('GET', '/bots/scout/images/abc') as RouteFound;
      expect(found.match.route.key, 'GET /bots/{id}/images/{imageId}');
      expect(found.match.params, {'id': 'scout', 'imageId': 'abc'});
    });

    test('a fixed segment wins over a parameter', () {
      final found = table.lookup('GET', '/bots') as RouteFound;
      expect(found.match.route.key, 'GET /bots');
    });

    test('a known path with another method; an unknown path', () {
      expect(table.lookup('PATCH', '/capabilities'), isA<RouteWrongMethod>());
      expect(table.lookup('GET', '/nothing/here'), isA<RouteUnknown>());
    });

    test('the generated routes match the contract', () {
      final yaml = File('contract/app.v1.yaml');
      final routes = parseContractRoutes(yaml.readAsStringSync());
      expect(
        File('lib/hermes/backend/contract_routes.g.dart').readAsStringSync(),
        renderContractRoutes(routes),
        reason: 'run: dart run tool/gen_hermes_routes.dart',
      );
      expect(routes.length, contractRoutes.length);
    });

    test('every moved handler is a contract route', () {
      for (final key in movedHandlers.keys) {
        expect(table.route(key), isNotNull, reason: key);
      }
    });

    test('every contract route has a handler: none answers 501', () {
      for (final r in contractRoutes) {
        expect(
          movedHandlers.containsKey('${r.method} ${r.template}'),
          isTrue,
          reason: '${r.method} ${r.template} (${r.operationId})',
        );
      }
    });
  });

  group('adapter', () {
    test('whole numbers go out as ints: the generated client reads ints', () {
      expect(
        jsonEncode(
          wholeNumbersAsInts({
            'count': 3.0,
            'ratio': 0.5,
            'list': [1.0, 2.5, 'x', null],
            'nested': {'at': 1700000000.0},
          }),
        ),
        '{"count":3,"ratio":0.5,"list":[1,2.5,"x",null],'
        '"nested":{"at":1700000000}}',
      );
      expect(wholeNumbersAsInts(double.infinity), double.infinity);
    });

    Dio dioWith(Map<String, HermesHandler> handlers) =>
        Dio(BaseOptions(baseUrl: 'https://h.example/prefix'))
          ..httpClientAdapter = HermesBackendAdapter(
            context: () => _NoContext.instance,
            handlers: handlers,
          );

    Future<Response<Object?>> send(Dio dio, String method, String path) =>
        dio.request<Object?>(
          path,
          options: Options(method: method, validateStatus: (_) => true),
        );

    test('a call not moved yet is 501 not_moved_yet', () async {
      final res = await send(dioWith({}), 'GET', '/tasks');
      expect(res.statusCode, 501);
      final body = res.data! as Map;
      expect(body['code'], 'not_moved_yet');
      expect(body['type'], 'urn:botbotbot:problem:not_moved_yet');
      expect(body['status'], 501);
      expect(body['detail'], contains('GET /tasks'));
      expect(body['correlationId'], res.headers.value('x-correlation-id'));
      expect(res.headers.value('content-type'), 'application/problem+json');
    });

    test('unknown paths are 404, other methods 405', () async {
      final dio = dioWith({});
      expect((await send(dio, 'GET', '/nope')).statusCode, 404);
      expect((await send(dio, 'PATCH', '/capabilities')).statusCode, 405);
    });

    test('hands the request to the handler, below the base path', () async {
      HermesRequest? seen;
      final dio = Dio(BaseOptions(baseUrl: 'https://h.example/prefix'))
        ..httpClientAdapter = HermesBackendAdapter(
          context: () => _NoContext.instance,
          handlers: {
            'POST /bots/{id}/hermes/v1/runs': (ctx, req) async {
              seen = req;
              return const HermesResponse.json({'ok': true}, status: 201);
            },
          },
        );
      final res = await dio.post<Object?>(
        '/bots/scout/hermes/v1/runs',
        data: {'input': 'hi'},
        queryParameters: {'x': 'y'},
        options: Options(headers: {'X-Correlation-Id': 'c-1'}),
      );
      expect(res.statusCode, 201);
      expect(res.data, {'ok': true});
      expect(res.headers.value('x-correlation-id'), 'c-1');
      expect(seen!.param('id'), 'scout');
      expect(seen!.queryParam('x'), 'y');
      expect(seen!.jsonBody, {'input': 'hi'});
      expect(seen!.correlationId, 'c-1');
    });

    for (final (error, status, code) in [
      (const HermesSignedOut('x'), 401, 'hermes_signed_out'),
      (const HermesTimeout('x'), 504, 'hermes_timeout'),
      (const HermesSocketClosed('x'), 503, 'hermes_unavailable'),
      (const HermesHttpError(422, detail: 'bad'), 400, 'validation_failed'),
      (const HermesHttpError(404), 404, 'not_found'),
      (const HermesHttpError(409), 409, 'conflict'),
      (const HermesHttpError(500), 502, 'hermes_error'),
      (const HermesRpcError(4001, 'no'), 502, 'hermes_error'),
      (const HermesProblem(404, 'bot_not_found'), 404, 'bot_not_found'),
      (StateError('bug'), 500, 'internal_error'),
    ]) {
      test('${error.runtimeType} answers $status $code', () async {
        final dio = Dio(BaseOptions(baseUrl: 'https://h.example'))
          ..httpClientAdapter = HermesBackendAdapter(
            context: () => _NoContext.instance,
            handlers: {'GET /capabilities': (ctx, req) async => throw error},
          );
        final res = await send(dio, 'GET', '/capabilities');
        expect(res.statusCode, status);
        expect((res.data! as Map)['code'], code);
      });
    }

    test('429 keeps Retry-After', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://h.example'))
        ..httpClientAdapter = HermesBackendAdapter(
          context: () => _NoContext.instance,
          handlers: {
            'GET /capabilities': (ctx, req) async =>
                throw const HermesHttpError(
                  429,
                  retryAfter: Duration(seconds: 12),
                ),
          },
        );
      final res = await send(dio, 'GET', '/capabilities');
      expect(res.statusCode, 429);
      expect(res.headers.value('retry-after'), '12');
      expect((res.data! as Map)['retryAfter'], 12);
    });

    test('Hermes not answering is a connection error (offline)', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://h.example'))
        ..httpClientAdapter = HermesBackendAdapter(
          context: () => _NoContext.instance,
          handlers: {
            'GET /capabilities': (ctx, req) async =>
                throw const HermesUnreachable('down'),
          },
        );
      await expectLater(
        dio.get<Object?>('/capabilities'),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.connectionError,
          ),
        ),
      );
    });
  });

  group('handlers against a fake Hermes', () {
    late FakeHermesServer server;
    late HermesMachine machine;
    late ApiClient api;

    setUp(() async {
      server = await FakeHermesServer.start();
      server.hermes.addProfile(
        'scout',
        displayName: 'Scout',
        botbotbot: {
          'color': '#7FB2F0',
          'role': 'Research',
          'background': {'kind': 'preset', 'preset': 'dusk'},
          'chats': [
            {
              'sessionId': 's1',
              'background': {'kind': 'none'},
            },
            {'sessionId': 's2', 'background': 'junk'},
          ],
        },
        avatarPng: tinyPng,
      );
      server.hermes.addProfile(
        'release-bot',
        botbotbot: {'hidden': true, 'color': 'red'},
      );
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

    test('GET /capabilities: version, standing, probed features', () async {
      server.hermes.statusOf['/api/webhooks'] = 404;
      final c = await api.getCapabilities();
      expect(c.apiVersion.value, 1);
      expect(c.companionVersion, 'hermes-direct');
      expect(c.hermes.version, '1.0.3');
      expect(c.hermes.standing?.value, 'tested');
      final features = {for (final f in c.features.hermes!) f.id.value: f};
      expect(features['chat']!.available, isTrue);
      expect(features['management']!.available, isTrue);
      expect(features['files']!.available, isTrue);
      expect(features['webhooks']!.available, isFalse);
      expect(features['webhooks']!.reason, contains('does not have it'));
      expect(c.features.push, isEmpty);
    });

    test('capabilities without durable admission turn chat off', () async {
      server.hermes.runtimeCapabilities = [];
      final c = await api.getCapabilities();
      final chat = c.features.hermes!.firstWhere((f) => f.id.value == 'chat');
      expect(chat.available, isFalse);
    });

    test('the probed features are kept for a while', () async {
      await api.getCapabilities();
      final probes = server.hermes.calls.length;
      await api.getCapabilities();
      // Only /api/status again.
      expect(server.hermes.calls.length, probes + 1);
    });

    test('GET /bots: profiles with our ui_meta, default first', () async {
      final bots = await api.listBots();
      expect([for (final b in bots) b.id], ['default', 'scout']);
      final main = bots.first;
      expect(main.displayName, 'Hermes');
      expect(main.color, botColors.first);
      expect(main.appearance!.avatar.kind.value, 'generated');
      final scout = bots[1];
      expect(scout.displayName, 'Scout');
      expect(scout.color, '#7FB2F0');
      expect(scout.role, 'Research');
      expect(scout.appearance!.avatar.kind.value, 'photo');
      final imageId = crypto.sha256
          .convert(tinyPng)
          .toString()
          .substring(0, 32);
      expect(scout.appearance!.avatar.imageId, imageId);
      expect(scout.appearance!.background.kind.value, 'preset');
      expect(scout.appearance!.chats.map((c) => c.sessionId), ['s1']);
    });

    test('GET /bots?includeHidden=true adds hidden bots', () async {
      final bots = await api.listBots(
        includeHidden: ListBotsIncludeHidden.true2,
      );
      final hidden = bots.firstWhere((b) => b.id == 'release-bot');
      expect(hidden.hidden, isTrue);
      expect(hidden.displayName, 'Release Bot');
      // Not a colour: the bot's own default.
      expect(hidden.color, defaultBotColor('release-bot'));
    });

    test('GET /bots/{id}/images/{imageId}: the avatar bytes', () async {
      final imageId = crypto.sha256
          .convert(tinyPng)
          .toString()
          .substring(0, 32);
      final dio = Dio(BaseOptions(baseUrl: server.address))
        ..httpClientAdapter = machine.adapter;
      final res = await dio.get<List<int>>(
        '/bots/scout/images/$imageId',
        options: Options(responseType: ResponseType.bytes),
      );
      expect(res.data, tinyPng);
      expect(res.headers.value('content-type'), 'image/png');

      final other = await dio.get<Object?>(
        '/bots/scout/images/${'0' * 32}',
        options: Options(validateStatus: (_) => true),
      );
      expect(other.statusCode, 404);
      expect((other.data! as Map)['code'], 'image_not_found');

      final nobody = await dio.get<Object?>(
        '/bots/nobody/images/$imageId',
        options: Options(validateStatus: (_) => true),
      );
      expect((nobody.data! as Map)['code'], 'bot_not_found');
    });

    test('a new avatar gets a new image id', () async {
      await api.listBots();
      final png2 = [...tinyPng, 0];
      server.hermes.avatars['scout'] =
          'data:image/png;base64,${base64.encode(png2)}';
      final id2 = crypto.sha256.convert(png2).toString().substring(0, 32);
      final dio = Dio(BaseOptions(baseUrl: server.address))
        ..httpClientAdapter = machine.adapter;
      final res = await dio.get<List<int>>(
        '/bots/scout/images/$id2',
        options: Options(responseType: ResponseType.bytes),
      );
      expect(res.data, png2);
    });

    test('GET /machine: gateway, scheduler, bots', () async {
      server.hermes.cronJobs = [
        {'id': 'j1', 'enabled': true, 'scheduler_heartbeat_age_s': 4},
        {'id': 'j2', 'enabled': false},
      ];
      final m = await api.getMachine();
      expect(m.name, '127.0.0.1');
      expect(m.hermesVersion, '1.0.3');
      expect(m.gateway.running, isTrue);
      expect(m.gateway.platforms.single.name, 'telegram');
      expect(m.scheduler.jobs, 2);
      expect(m.scheduler.activeJobs, 1);
      expect(m.bots, 3);
    });

    test('a lost sign-in answers 401 hermes_signed_out', () async {
      server.hermes.revokeAll();
      await expectLater(
        api.listBots(),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            401,
          ),
        ),
      );
      expect(
        HermesCredential.decode(await DeviceTokenStore().read()),
        isNotNull,
      );
    });
  });
}

/// For handlers that do not touch Hermes.
class _NoContext implements HermesContext {
  _NoContext._();
  static final instance = _NoContext._();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
