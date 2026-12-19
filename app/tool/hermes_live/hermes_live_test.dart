// Live smoke test against a real Hermes (Web Access with sign-in on). Not
// part of `flutter test` (it lives outside test/). Run from app/:
//
//   HERMES_URL=http://127.0.0.1:43120 HERMES_USER=admin HERMES_PASSWORD=... \
//   HERMES_TOKEN=<deployment token, optional> \
//     flutter test tool/hermes_live/hermes_live_test.dart
//
// It signs in the way the app does (username and password; the browser flow
// with a scripted browser; a deployment token), lists the bots through the
// backend adapter and the generated client, calls `gateway.ping` and
// `session.active_list` on the socket, renews, and signs out (the tokens
// must stop working).
import 'dart:convert';
import 'dart:io';

import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:botbotbot/hermes/auth/hermes_sign_in.dart';
import 'package:botbotbot/hermes/auth/loopback_redirect.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

final _env = Platform.environment;
final address = _env['HERMES_URL'] ?? 'http://127.0.0.1:43120';
final user = _env['HERMES_USER'] ?? 'admin';
final password = _env['HERMES_PASSWORD'] ?? '';
final token = _env['HERMES_TOKEN'];

void log(String step, Object what) => stdout.writeln('[$step] $what');

/// A scripted system browser for the password provider's page: follows the
/// native authorize redirect, posts the form the login page would post (with
/// its cookies), and opens the loopback URL Hermes sends it to.
Future<void> scriptedBrowser(Uri authorize) async {
  final client = HttpClient();
  try {
    final start = await client.getUrl(authorize)
      ..followRedirects = false;
    final res = await start.close();
    await res.drain<void>();
    final cookie = res.cookies.map((c) => '${c.name}=${c.value}').join('; ');
    log(
      'browser',
      'authorize ${res.statusCode} -> ${res.headers.value('location')}',
    );
    final login = await client.postUrl(
      Uri.parse('$address/auth/password-login'),
    );
    login.headers
      ..contentType = ContentType.json
      ..set('cookie', cookie);
    login.write(
      jsonEncode({
        'provider': 'basic',
        'username': user,
        'password': password,
        'next': '',
      }),
    );
    final done = await login.close();
    final body = jsonDecode(await done.transform(utf8.decoder).join()) as Map;
    final next = Uri.parse(body['next'] as String);
    log(
      'browser',
      'password-login ${done.statusCode}, back to ${next.replace(query: '')}',
    );
    final back = await client.getUrl(next);
    final page = await back.close();
    log('browser', 'loopback page ${page.statusCode}');
    await page.drain<void>();
  } finally {
    client.close();
  }
}

void main() {
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});

  test('live: sign in, bots through the adapter, socket, sign out', () async {
    final signIn = HermesSignIn(address);
    final options = await signIn.discover();
    log('discover', {
      'version': options.version,
      'providers': [
        for (final p in options.providers)
          '${p.name}${p.password ? ' (password)' : ''}',
      ],
      'token': options.tokenAccepted,
    });

    final c = await signIn.withPassword(username: user, password: password);
    log(
      'password',
      'kind=${c.kind.name} provider=${c.provider} user=${c.userId} '
          'expires=${c.expiresAt} refresh=${c.refreshToken != null} gateway=${c.cookieGateway}',
    );
    expect(c.refreshToken, isNotNull);

    final machine = HermesMachine(address: address);
    await machine.credentials.write(c);
    final dio = Dio(BaseOptions(baseUrl: address))
      ..httpClientAdapter = machine.adapter;
    final client = api.CompanionApi(dio).api;

    final caps = await client.getCapabilities();
    log(
      'GET /capabilities',
      'hermes ${caps.hermes.version} ${caps.hermes.standing?.value} '
          'off: ${[for (final f in caps.features.hermes ?? const <api.HermesFeature>[])
            if (!f.available) '${f.id.value}: ${f.reason}']}',
    );
    final bots = await client.listBots(
      includeHidden: api.ListBotsIncludeHidden.true2,
    );
    for (final b in bots) {
      log(
        'GET /bots',
        '${b.id} "${b.displayName}" ${b.color} role=${b.role} hidden=${b.hidden} '
            'avatar=${b.appearance?.avatar.kind.value}/${b.appearance?.avatar.imageId}',
      );
      final imageId = b.appearance?.avatar.imageId;
      if (imageId != null) {
        final bytes = await client.getBotImage(id: b.id, imageId: imageId);
        log('GET /bots/${b.id}/images', '${bytes.length} bytes');
      }
    }
    expect(bots.first.id, 'default');
    final m = await client.getMachine();
    log(
      'GET /machine',
      '${m.name} ${m.hermesVersion} ${m.overall} gateway=${m.gateway.state} bots=${m.bots}',
    );
    try {
      await client.listDevices();
      fail('GET /devices stays with the companion');
    } on DioException catch (e) {
      log(
        'GET /devices',
        '${e.response?.statusCode} ${(e.response?.data as Map?)?['code']}',
      );
      expect(e.response?.statusCode, 501);
    }

    await machine.socket.call('gateway.ping');
    log(
      'socket',
      'gateway.ping ok; ready=${machine.socket.readyPayload?.keys.toList()}',
    );
    final active = await machine.socket.callMap('session.active_list', {});
    log(
      'socket',
      'session.active_list: ${(active['sessions'] as List).length} live',
    );

    final renewed = await signIn.renew(c);
    await machine.credentials.write(renewed);
    log('renew', 'new access differs=${renewed.accessToken != c.accessToken}');
    await machine.signOut();
    final after =
        await Dio(BaseOptions(baseUrl: address, validateStatus: (_) => true))
            .get<Object?>(
              '/api/profiles',
              options: Options(
                headers: {'authorization': 'Bearer ${renewed.accessToken}'},
              ),
            );
    log('sign-out', 'access token afterwards: ${after.statusCode}');
    expect(after.statusCode, 401);
    try {
      await signIn.renew(renewed);
      fail('the refresh token should be revoked');
    } on Exception catch (e) {
      log('sign-out', 'refresh afterwards: $e');
    }

    final b = await signIn.withBrowser(
      open: scriptedBrowser,
      donePage: const BrowserDonePage(
        title: 'Signed in',
        message: 'Go back to the app.',
      ),
    );
    log(
      'browser',
      'kind=${b.kind.name} provider=${b.provider} refresh=${b.refreshToken != null}',
    );
    await signIn.signOut(b);
    final dead =
        await Dio(BaseOptions(baseUrl: address, validateStatus: (_) => true))
            .get<Object?>(
              '/api/profiles',
              options: Options(
                headers: {'authorization': 'Bearer ${b.accessToken}'},
              ),
            );
    log(
      'browser sign-out',
      'access token afterwards: ${dead.statusCode} (cookie suffix found at sign-out)',
    );
    expect(dead.statusCode, 401);

    if (token != null) {
      final t = await signIn.withToken(token!);
      log(
        'token',
        'kind=${t.kind.name} provider=${t.provider} user=${t.userId}',
      );
      final tm = HermesMachine(address: address);
      await tm.credentials.write(t);
      final r = await tm.socket.callMap('session.active_list', {
        'profile': 'default',
      });
      log(
        'token socket',
        'session.active_list: ${(r['sessions'] as List).length} live',
      );
      await tm.close();
      expect(t.kind, HermesSignInKind.token);
    }
    await machine.close();
    signIn.close();
  }, timeout: const Timeout(Duration(minutes: 3)));
}
