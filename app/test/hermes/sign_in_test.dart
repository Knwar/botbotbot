import 'dart:convert';
import 'dart:io';

import 'package:botbotbot/core/auth/device_token_store.dart';
import 'package:botbotbot/hermes/auth/hermes_address.dart';
import 'package:botbotbot/hermes/auth/hermes_credential.dart';
import 'package:botbotbot/hermes/auth/hermes_sign_in.dart';
import 'package:botbotbot/hermes/auth/loopback_redirect.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_hermes.dart';

const _done = BrowserDonePage(title: 'Signed in', message: 'Go back <now>');

/// A browser that signs in at once and follows the redirect.
BrowserOpener browserFor(FakeHermes h, {List<Uri>? opened}) => (uri) async {
  opened?.add(uri);
  final back = h.approveInBrowser(uri);
  final client = HttpClient();
  try {
    final res = await (await client.getUrl(back)).close();
    await res.drain<void>();
  } finally {
    client.close();
  }
};

void main() {
  group('HermesCredential', () {
    final now = DateTime.utc(2026, 5, 1, 12);

    test('encodes and decodes', () {
      final c = HermesCredential(
        kind: HermesSignInKind.password,
        accessToken: 'at',
        refreshToken: 'rt',
        expiresAt: now.add(const Duration(hours: 1)),
        issuedAt: now,
        provider: 'basic',
        userId: 'admin',
        cookieGateway: '_abc',
      );
      final back = HermesCredential.decode(c.encode())!;
      expect(back.kind, HermesSignInKind.password);
      expect(back.accessToken, 'at');
      expect(back.refreshToken, 'rt');
      expect(back.expiresAt, c.expiresAt);
      expect(back.issuedAt, now);
      expect(back.provider, 'basic');
      expect(back.userId, 'admin');
      expect(back.cookieGateway, '_abc');
      expect(HermesCredential.isHermes(c.encode()), isTrue);
    });

    test('a companion device token or garbage is not one', () {
      expect(HermesCredential.decode('bbb_token'), isNull);
      expect(HermesCredential.decode('{"type":"other"}'), isNull);
      expect(HermesCredential.decode('{nope'), isNull);
      expect(HermesCredential.decode(null), isNull);
    });

    test('renews a minute early, or half way for short tokens', () {
      HermesCredential c(Duration life) => HermesCredential(
        kind: HermesSignInKind.password,
        accessToken: 'at',
        refreshToken: 'rt',
        issuedAt: now,
        expiresAt: now.add(life),
      );
      final hour = c(const Duration(hours: 1));
      expect(hour.needsRenewal(now.add(const Duration(minutes: 58))), isFalse);
      expect(hour.needsRenewal(now.add(const Duration(minutes: 59))), isTrue);
      final short = c(const Duration(seconds: 60));
      expect(short.needsRenewal(now.add(const Duration(seconds: 29))), isFalse);
      expect(short.needsRenewal(now.add(const Duration(seconds: 30))), isTrue);
      const token = HermesCredential(
        kind: HermesSignInKind.token,
        accessToken: 't',
      );
      expect(token.renewable, isFalse);
      expect(token.needsRenewal(now), isFalse);
    });

    test('the store keeps the active slot in step', () async {
      // ignore: invalid_use_of_visible_for_testing_member
      FlutterSecureStorage.setMockInitialValues({
        ServerStore.urlKey: 'http://h.example',
      });
      final store = HermesCredentialStore('http://h.example');
      const c = HermesCredential(
        kind: HermesSignInKind.token,
        accessToken: 'tok',
      );
      await store.write(c);
      expect((await store.read())!.accessToken, 'tok');
      expect(
        HermesCredential.decode(await DeviceTokenStore().read()),
        isNotNull,
      );
      await store.clear();
      expect(await store.read(), isNull);
    });
  });

  group('HermesAddress', () {
    test('normalizes and reads QR codes', () {
      expect(
        HermesAddress.normalize('h.example:9119/'),
        'https://h.example:9119',
      );
      expect(
        HermesAddress.fromScan(
          'botbotbot://hermes?u=http%3A%2F%2F10.0.0.2%3A9119',
        ),
        'http://10.0.0.2:9119',
      );
      expect(
        HermesAddress.fromScan(
          'botbotbot://pair?u=https%3A%2F%2Fa.example&c=X',
        ),
        'https://a.example',
      );
      expect(HermesAddress.fromScan('https://b.example/'), 'https://b.example');
      expect(HermesAddress.fromScan('hello'), isNull);
    });

    test('the socket URL keeps a path prefix', () {
      expect(
        HermesAddress.socketUri('https://h.example/hermes').toString(),
        'wss://h.example/hermes/api/ws',
      );
      expect(
        HermesAddress.socketUri('http://127.0.0.1:9119').toString(),
        'ws://127.0.0.1:9119/api/ws',
      );
    });
  });

  group('HermesSignIn', () {
    late FakeHermes hermes;
    late HermesSignIn signIn;

    setUp(() {
      hermes = FakeHermes();
      signIn = HermesSignIn(
        'http://h.example',
        adapter: FakeHermesAdapter(hermes),
      );
    });
    tearDown(() => signIn.close());

    test('discover lists what the machine offers', () async {
      final o = await signIn.discover();
      expect(o.version, '1.0.3');
      expect(o.authRequired, isTrue);
      expect(o.passwordProviders.map((p) => p.name), ['basic']);
      expect(o.browserProviders.map((p) => p.displayName), ['Company account']);
      expect(o.tokenAccepted, isTrue);

      hermes.sessionTokenProvider = false;
      expect((await signIn.discover()).tokenAccepted, isFalse);
    });

    test('discover tells a non-Hermes address', () async {
      hermes.notHermes = true;
      await expectLater(signIn.discover(), throwsA(isA<HermesNotHermes>()));
    });

    test('password: native flow with PKCE, the code from JSON', () async {
      final c = await signIn.withPassword(
        username: 'admin',
        password: 'secret-pw',
      );
      expect(c.kind, HermesSignInKind.password);
      expect(hermes.sessions[c.accessToken], c.refreshToken);
      expect(c.provider, 'basic');
      expect(c.cookieGateway, hermes.cookieSuffix);
      expect(c.expiresAt, isNotNull);
      expect(hermes.calls, [
        'GET /api/status',
        'GET /api/auth/providers',
        'GET /auth/native/authorize',
        'POST /auth/password-login',
        'POST /auth/native/token',
      ]);
    });

    test('password: refused, rate limited, no password provider', () async {
      await expectLater(
        signIn.withPassword(username: 'admin', password: 'nope'),
        throwsA(isA<HermesSignInRefused>()),
      );
      hermes.rateLimited = true;
      await expectLater(
        signIn.withPassword(username: 'admin', password: 'secret-pw'),
        throwsA(
          isA<HermesSignInRateLimited>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 30),
          ),
        ),
      );
      hermes.providers.removeAt(0);
      await expectLater(
        signIn.withPassword(username: 'admin', password: 'secret-pw'),
        throwsA(isA<HermesSignInUnavailable>()),
      );
    });

    test('token: checked with /api/auth/me', () async {
      final c = await signIn.withToken(' ${hermes.deploymentToken} ');
      expect(c.kind, HermesSignInKind.token);
      expect(c.accessToken, hermes.deploymentToken);
      expect(c.provider, 'session-token');
      expect(c.renewable, isFalse);
      await expectLater(
        signIn.withToken('wrong'),
        throwsA(isA<HermesSignInRefused>()),
      );
      await expectLater(
        signIn.withToken('two words'),
        throwsA(isA<HermesSignInRefused>()),
      );
    });

    test('renew rotates; a used refresh token signs out', () async {
      final c = await signIn.withPassword(
        username: 'admin',
        password: 'secret-pw',
      );
      final next = await signIn.renew(c);
      expect(next.accessToken, isNot(c.accessToken));
      expect(next.cookieGateway, c.cookieGateway);
      expect(hermes.sessions.containsKey(c.accessToken), isFalse);
      await expectLater(signIn.renew(c), throwsA(isA<HermesSignedOut>()));
    });

    test('sign-out sends the tokens as cookies and revokes them', () async {
      final c = await signIn.withPassword(
        username: 'admin',
        password: 'secret-pw',
      );
      await signIn.signOut(c);
      expect(hermes.sessions, isEmpty);
      await expectLater(signIn.renew(c), throwsA(isA<HermesSignedOut>()));
    });

    test('sign-out finds the cookie suffix when it is not known', () async {
      final c = await signIn.withPassword(
        username: 'admin',
        password: 'secret-pw',
      );
      await signIn.signOut(
        HermesCredential(
          kind: c.kind,
          accessToken: c.accessToken,
          refreshToken: c.refreshToken,
        ),
      );
      expect(hermes.sessions, isEmpty);
      expect(hermes.calls.where((x) => x == 'POST /auth/logout'), hasLength(2));
    });

    test('a token sign-in is not revoked from the phone', () async {
      final c = await signIn.withToken(hermes.deploymentToken);
      hermes.calls.clear();
      await signIn.signOut(c);
      expect(hermes.calls, isEmpty);
    });

    test('no answer is HermesUnreachable', () async {
      final s = HermesSignIn('http://127.0.0.1:1');
      await expectLater(s.discover(), throwsA(isA<HermesUnreachable>()));
      s.close();
    });
  });

  group('browser sign-in', () {
    late FakeHermesServer server;
    late HermesSignIn signIn;

    setUp(() async {
      server = await FakeHermesServer.start();
      signIn = HermesSignIn(server.address);
    });
    tearDown(() async {
      signIn.close();
      await server.close();
    });

    test('opens Hermes, comes back to the loopback, redeems', () async {
      final opened = <Uri>[];
      final c = await signIn.withBrowser(
        open: browserFor(server.hermes, opened: opened),
        donePage: _done,
        provider: 'oidc',
      );
      expect(c.kind, HermesSignInKind.browser);
      expect(server.hermes.sessions[c.accessToken], c.refreshToken);
      final q = opened.single.queryParameters;
      expect(opened.single.path, '/auth/native/authorize');
      expect(q['provider'], 'oidc');
      expect(q['code_challenge_method'], 'S256');
      expect(q['redirect_uri'], startsWith('http://127.0.0.1:'));
    });

    test('a browser that never comes back is cancelled', () async {
      await expectLater(
        signIn.withBrowser(
          open: (_) async {},
          donePage: _done,
          timeout: const Duration(milliseconds: 200),
        ),
        throwsA(isA<HermesSignInCancelled>()),
      );
    });

    test('an error back from Hermes is cancelled', () async {
      await expectLater(
        signIn.withBrowser(
          open: (uri) async {
            final back = Uri.parse(uri.queryParameters['redirect_uri']!)
                .replace(queryParameters: {'error': 'access_denied'});
            final client = HttpClient();
            await (await (await client.getUrl(back)).close()).drain<void>();
            client.close();
          },
          donePage: _done,
        ),
        throwsA(isA<HermesSignInCancelled>()),
      );
    });

    test('the loopback page escapes its text', () async {
      final loop = await LoopbackRedirect.start(_done);
      final client = HttpClient();
      final res = await (await client.getUrl(
        loop.redirectUri.replace(queryParameters: {'code': 'c', 'state': 's'}),
      )).close();
      final html = await utf8.decoder.bind(res).join();
      client.close();
      expect(html, contains('Signed in'));
      expect(html, isNot(contains('<now>')));
      expect((await loop.callback).queryParameters['code'], 'c');
      await loop.close();
    });
  });
}
