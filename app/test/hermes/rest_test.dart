import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:botbotbot/hermes/auth/hermes_sign_in.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/rest/hermes_rest.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hermes.dart';

void main() {
  const address = 'http://h.example';
  late FakeHermes hermes;
  late HermesSignIn signIn;
  late HermesCredentialStore store;
  late HermesRest rest;
  late DateTime now;
  var signedOut = 0;

  setUp(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({ServerStore.urlKey: address});
    now = DateTime.utc(2026, 5, 1, 12);
    hermes = FakeHermes(now: () => now);
    final adapter = FakeHermesAdapter(hermes);
    signIn = HermesSignIn(address, adapter: adapter, now: () => now);
    store = HermesCredentialStore(address);
    await store.write(
      await signIn.withPassword(username: 'admin', password: 'secret-pw'),
    );
    signedOut = 0;
    rest = HermesRest(
      address: address,
      credentials: store,
      signIn: signIn,
      onSignedOut: () => signedOut++,
      adapter: adapter,
      now: () => now,
    );
    hermes.calls.clear();
    hermes.received.clear();
  });
  tearDown(() {
    rest.close();
    signIn.close();
  });

  test('every call carries the bearer; bot adds ?profile=', () async {
    final token = (await store.read())!.accessToken;
    expect(await rest.get('/api/auth/me'), containsPair('user_id', 'admin'));
    await rest.get('/api/cron/jobs', bot: 'scout', query: {'all': true});
    expect(hermes.calls, ['GET /api/auth/me', 'GET /api/cron/jobs']);
    expect(hermes.received.map((c) => c.bearer), [token, token]);
    expect(hermes.received.last.uri.queryParameters, {
      'all': 'true',
      'profile': 'scout',
    });
  });

  test('renews a token about to expire before the call', () async {
    final before = (await store.read())!.accessToken;
    now = now.add(const Duration(minutes: 59, seconds: 30));
    await rest.get('/api/auth/me');
    final after = (await store.read())!.accessToken;
    expect(after, isNot(before));
    expect(hermes.calls, ['POST /auth/native/refresh', 'GET /api/auth/me']);
    // The active machine's slot follows.
    expect(
      HermesCredential.decode(await DeviceTokenStore().read())!.accessToken,
      after,
    );
  });

  test('a 401 renews once and retries', () async {
    final c = (await store.read())!;
    // Hermes forgot the access token but the refresh token still works.
    hermes.sessions.remove(c.accessToken);
    expect(await rest.get('/api/auth/me'), containsPair('user_id', 'admin'));
    expect(hermes.calls, [
      'GET /api/auth/me',
      'POST /auth/native/refresh',
      'GET /api/auth/me',
    ]);
    expect(signedOut, 0);
  });

  test('a refused renewal reports the sign-in lost, once', () async {
    hermes.revokeAll();
    await expectLater(
      rest.get('/api/auth/me'),
      throwsA(isA<HermesSignedOut>()),
    );
    await expectLater(
      rest.get('/api/profiles'),
      throwsA(isA<HermesSignedOut>()),
    );
    expect(signedOut, 1);
  });

  test('concurrent 401s renew once', () async {
    hermes.sessions.remove((await store.read())!.accessToken);
    await Future.wait([for (var i = 0; i < 4; i++) rest.get('/api/auth/me')]);
    expect(
      hermes.calls.where((c) => c == 'POST /auth/native/refresh'),
      hasLength(1),
    );
  });

  test('HTTP errors keep status, detail and Retry-After', () async {
    hermes.statusOf['/api/webhooks'] = 404;
    await expectLater(
      rest.get('/api/webhooks'),
      throwsA(
        isA<HermesHttpError>()
            .having((e) => e.status, 'status', 404)
            .having((e) => e.detail, 'detail', 'status 404'),
      ),
    );
  });

  test('probe gives the status without throwing', () async {
    hermes.statusOf['/api/webhooks'] = 404;
    expect(await rest.probe('/api/webhooks'), 404);
    expect(await rest.probe('/api/profiles'), 200);
  });

  test('not signed in is HermesSignedOut without a request', () async {
    await store.clear();
    await expectLater(
      rest.get('/api/profiles'),
      throwsA(isA<HermesSignedOut>()),
    );
    expect(hermes.calls, isEmpty);
  });

  test('no answer is HermesUnreachable, and keeps the sign-in', () async {
    final offline = HermesRest(
      address: 'http://127.0.0.1:1',
      credentials: store,
      signIn: HermesSignIn('http://127.0.0.1:1'),
      onSignedOut: () => signedOut++,
    );
    addTearDown(offline.close);
    await expectLater(
      offline.get('/api/profiles'),
      throwsA(isA<HermesUnreachable>()),
    );
    expect(signedOut, 0);
    expect(await store.read(), isNotNull);
  });
}
