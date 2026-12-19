import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';

import '../../core/network/failure.dart' show parseRetryAfter;
import '../hermes_errors.dart';
import 'hermes_credential.dart';
import 'loopback_redirect.dart';

/// One of Hermes's login providers (`/api/auth/providers`).
class HermesLoginProvider {
  const HermesLoginProvider({
    required this.name,
    required this.displayName,
    required this.password,
  });

  final String name;
  final String displayName;

  /// Username and password (signed in from the app); otherwise the provider
  /// signs in in the browser (OIDC, Nous account).
  final bool password;
}

/// What a Hermes machine offers before sign-in (`/api/status` and
/// `/api/auth/providers`, both public).
class HermesSignInOptions {
  const HermesSignInOptions({
    required this.version,
    required this.authRequired,
    required this.providers,
    required this.tokenAccepted,
  });

  final String version;

  /// False on a Hermes without Web Access sign-in (loopback): only a token
  /// opens it.
  final bool authRequired;
  final List<HermesLoginProvider> providers;

  /// Whether a deployment token (`session-token` provider) is accepted.
  final bool tokenAccepted;

  Iterable<HermesLoginProvider> get passwordProviders =>
      providers.where((p) => p.password);
  Iterable<HermesLoginProvider> get browserProviders =>
      providers.where((p) => !p.password);
}

/// Opens [url] in the system browser (url_launcher in the app).
typedef BrowserOpener = Future<void> Function(Uri url);

/// Signs this phone in to one Hermes machine's Web Access, the way Hermes's
/// desktop app does (RFC 8252 native flow, `hermes_cli/dashboard_auth`):
///
/// - **password**: `/auth/native/authorize` → `/auth/password-login` (its
///   JSON `next` carries the one-time code) → `/auth/native/token`, all from
///   here. The password is used once and never stored.
/// - **browser**: the same flow for an OIDC provider or a Nous account, in
///   the system browser, back to a [LoopbackRedirect] on `127.0.0.1`.
/// - **token**: a deployment token, checked with `/api/auth/me`.
///
/// Each sign-in is this phone's own: renewable ([renew], tokens rotate) and
/// revocable ([signOut]). The PKCE verifier never leaves the phone.
class HermesSignIn {
  HermesSignIn(
    this.address, {
    HttpClientAdapter? adapter,
    DateTime Function()? now,
    Random? random,
  }) : _now = now ?? DateTime.now,
       _random = random ?? Random.secure(),
       _dio = Dio(
         BaseOptions(
           baseUrl: address,
           connectTimeout: const Duration(seconds: 10),
           sendTimeout: const Duration(seconds: 20),
           receiveTimeout: const Duration(seconds: 30),
           followRedirects: false,
           validateStatus: (_) => true,
           responseType: ResponseType.plain,
           headers: {'accept': 'application/json'},
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  /// The machine's Web Access address.
  final String address;
  final Dio _dio;
  final DateTime Function() _now;
  final Random _random;

  /// The redirect the password flow names; Hermes never calls it there (the
  /// code comes back in JSON).
  static const unusedRedirect = 'http://127.0.0.1:9/botbotbot';

  static final _pkceCookie = RegExp(
    r'^(?:__Host-|__Secure-)?hermes_session_pkce(_[0-9a-f]+)?$',
  );
  static final _sessionCookie = RegExp(
    r'^(?:__Host-|__Secure-)?hermes_session_(?:at|rt)(_[0-9a-f]+)?$',
  );

  /// What the machine offers. Throws [HermesNotHermes] when the address is
  /// not a Hermes Web Access, [HermesUnreachable] when it does not answer.
  Future<HermesSignInOptions> discover() async {
    final status = await _send('GET', '/api/status');
    final s = _json(status);
    if (status.statusCode != 200 || s is! Map || s['version'] is! String) {
      throw HermesNotHermes('GET /api/status answered ${status.statusCode}');
    }
    final names = [
      for (final p in (s['auth_providers'] as List?) ?? const []) '$p',
    ];
    final listed = await _send('GET', '/api/auth/providers');
    final body = _json(listed);
    final providers = <HermesLoginProvider>[
      if (listed.statusCode == 200 && body is Map)
        for (final p in (body['providers'] as List?) ?? const [])
          if (p is Map && p['name'] is String)
            HermesLoginProvider(
              name: p['name'] as String,
              displayName: p['display_name'] is String
                  ? p['display_name'] as String
                  : p['name'] as String,
              password: p['supports_password'] == true,
            ),
    ];
    return HermesSignInOptions(
      version: s['version'] as String,
      authRequired: s['auth_required'] != false,
      providers: providers,
      tokenAccepted:
          names.contains('session-token') || s['auth_required'] == false,
    );
  }

  /// Signs in with a username and password. [provider] defaults to the
  /// machine's first password provider.
  Future<HermesCredential> withPassword({
    required String username,
    required String password,
    String? provider,
  }) async {
    final chosen =
        provider ?? (await discover()).passwordProviders.firstOrNull?.name;
    if (chosen == null) {
      throw const HermesSignInUnavailable('no username and password sign-in');
    }
    final pkce = _pkce();
    final state = _b64(_bytes(16));
    final start = await _send(
      'GET',
      '/auth/native/authorize',
      query: {
        'provider': chosen,
        'code_challenge': pkce.challenge,
        'code_challenge_method': 'S256',
        'redirect_uri': unusedRedirect,
        'state': state,
        'public_host_hop': '1',
      },
    );
    if (start.statusCode == 404) {
      throw HermesSignInUnavailable('no provider "$chosen"');
    }
    if (!const {302, 303, 307}.contains(start.statusCode)) {
      throw _httpError(start, 'Hermes did not start the sign-in');
    }
    final cookies = _setCookies(start);
    final gateway = cookies.keys
        .map((n) => _pkceCookie.firstMatch(n))
        .nonNulls
        .map((m) => m.group(1) ?? '')
        .firstOrNull;
    final login = await _send(
      'POST',
      '/auth/password-login',
      body: {
        'provider': chosen,
        'username': username,
        'password': password,
        'next': '',
      },
      cookie: cookies.entries.map((e) => '${e.key}=${e.value}').join('; '),
    );
    switch (login.statusCode) {
      case 401:
        throw const HermesSignInRefused('username or password not accepted');
      case 429:
        throw HermesSignInRateLimited(_retryAfter(login));
      case 404:
        throw HermesSignInUnavailable('no password provider "$chosen"');
      case 200:
        break;
      default:
        throw _httpError(login, 'Hermes refused the sign-in');
    }
    final next = (_json(login) as Map?)?['next'];
    final back = next is String ? Uri.tryParse(next) : null;
    final code = back?.queryParameters['code'];
    if (code == null || back!.queryParameters['state'] != state) {
      throw const HermesProtocolError('Hermes sent no sign-in code');
    }
    return _redeem(
      code,
      pkce.verifier,
      HermesSignInKind.password,
      cookieGateway: gateway,
    );
  }

  /// Signs in with a deployment token (checked with `/api/auth/me`).
  Future<HermesCredential> withToken(String token) async {
    final t = token.trim();
    if (t.isEmpty || t.contains(RegExp(r'\s'))) {
      throw const HermesSignInRefused('not a token');
    }
    final me = await _send('GET', '/api/auth/me', bearer: t);
    if (me.statusCode == 401 || me.statusCode == 403) {
      throw const HermesSignInRefused('token not accepted');
    }
    if (me.statusCode != 200) throw _httpError(me, 'Hermes refused the token');
    final body = _json(me);
    final m = body is Map ? body : const <String, Object?>{};
    return HermesCredential(
      kind: HermesSignInKind.token,
      accessToken: t,
      provider: m['provider'] is String ? m['provider'] as String : null,
      userId: m['user_id'] is String ? m['user_id'] as String : null,
      issuedAt: _now().toUtc(),
    );
  }

  /// Signs in in the system browser: [open] shows Hermes's sign-in page
  /// (for [provider], or Hermes's own chooser), which sends the browser back
  /// to a [LoopbackRedirect] here. Throws [HermesSignInCancelled] when the
  /// browser does not come back within [timeout].
  Future<HermesCredential> withBrowser({
    required BrowserOpener open,
    required BrowserDonePage donePage,
    String? provider,
    Duration timeout = const Duration(minutes: 5),
  }) async {
    final pkce = _pkce();
    final state = _b64(_bytes(24));
    final loopback = await LoopbackRedirect.start(donePage);
    try {
      final authorize = Uri.parse(address).replace(
        path: '${_basePath()}auth/native/authorize',
        queryParameters: {
          'provider': ?provider,
          'code_challenge': pkce.challenge,
          'code_challenge_method': 'S256',
          'redirect_uri': loopback.redirectUri.toString(),
          'state': state,
        },
      );
      await open(authorize);
      final back = await loopback.callback.timeout(
        timeout,
        onTimeout: () => throw const HermesSignInCancelled(),
      );
      final q = back.queryParameters;
      final code = q['code'];
      if (q['error'] != null || code == null) {
        throw HermesSignInCancelled(q['error'] ?? 'no code');
      }
      if (q['state'] != state) {
        throw const HermesProtocolError('sign-in state does not match');
      }
      return await _redeem(code, pkce.verifier, HermesSignInKind.browser);
    } finally {
      await loopback.close();
    }
  }

  /// New tokens for [credential] (they rotate). Throws [HermesSignedOut]
  /// when Hermes refuses the refresh token.
  Future<HermesCredential> renew(HermesCredential credential) async {
    final refresh = credential.refreshToken;
    if (!credential.renewable || refresh == null) {
      throw const HermesSignedOut('this sign-in cannot be renewed');
    }
    final res = await _send(
      'POST',
      '/auth/native/refresh',
      body: {'refresh_token': refresh, 'provider': credential.provider ?? ''},
    );
    if (res.statusCode == 401 || res.statusCode == 400) {
      throw const HermesSignedOut('Hermes refused to renew the sign-in');
    }
    if (res.statusCode != 200) throw _httpError(res, 'renewal failed');
    return _credential(
      _json(res),
      credential.kind,
      cookieGateway: credential.cookieGateway,
    );
  }

  /// Ends [credential] on Hermes (its access and refresh token stop
  /// working). `/auth/logout` reads the session cookies, not the bearer, so
  /// the tokens go as cookies under this Web Access's suffix. A deployment
  /// token is left alone: it is the machine's, not this phone's.
  Future<void> signOut(HermesCredential credential) async {
    if (credential.kind == HermesSignInKind.token) return;
    final suffix = credential.cookieGateway ?? await _cookieSuffix();
    final at = credential.accessToken;
    final rt = credential.refreshToken;
    final cookie = [
      for (final p in const ['', '__Host-', '__Secure-']) ...[
        '${p}hermes_session_at$suffix=$at',
        if (rt != null) '${p}hermes_session_rt$suffix=$rt',
      ],
    ].join('; ');
    final res = await _send('POST', '/auth/logout', cookie: cookie);
    if ((res.statusCode ?? 0) >= 500) throw _httpError(res, 'sign-out failed');
  }

  /// The cookie suffix, from the names a bare `/auth/logout` clears (it
  /// revokes nothing without cookies).
  Future<String> _cookieSuffix() async {
    final res = await _send('POST', '/auth/logout');
    for (final name in _setCookies(res).keys) {
      final m = _sessionCookie.firstMatch(name);
      if (m != null) return m.group(1) ?? '';
    }
    return '';
  }

  Future<HermesCredential> _redeem(
    String code,
    String verifier,
    HermesSignInKind kind, {
    String? cookieGateway,
  }) async {
    final res = await _send(
      'POST',
      '/auth/native/token',
      body: {'code': code, 'code_verifier': verifier},
    );
    if (res.statusCode != 200) throw _httpError(res, 'code not redeemed');
    return _credential(_json(res), kind, cookieGateway: cookieGateway);
  }

  HermesCredential _credential(
    Object? body,
    HermesSignInKind kind, {
    String? cookieGateway,
  }) {
    try {
      return HermesCredential.fromTokenResponse(
        body,
        kind: kind,
        now: _now(),
        cookieGateway: cookieGateway,
      );
    } on FormatException catch (e) {
      throw HermesProtocolError(e.message);
    }
  }

  String _basePath() {
    final p = Uri.parse(address).path;
    return p.endsWith('/') ? p : '$p/';
  }

  Future<Response<String>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    String? cookie,
    String? bearer,
  }) async {
    try {
      return await _dio.request<String>(
        path,
        queryParameters: query,
        data: body,
        options: Options(
          method: method,
          contentType: body == null ? null : Headers.jsonContentType,
          headers: {
            'cookie': ?(cookie == null || cookie.isEmpty ? null : cookie),
            'authorization': ?(bearer == null ? null : 'Bearer $bearer'),
          },
        ),
      );
    } on DioException catch (e) {
      throw HermesUnreachable(e.message ?? e.type.name);
    }
  }

  static Object? _json(Response<String> res) {
    final text = res.data;
    if (text == null || text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  /// `name → value` of every `Set-Cookie` (attributes dropped).
  static Map<String, String> _setCookies(Response<Object?> res) => {
    for (final c in res.headers['set-cookie'] ?? const <String>[])
      if (c.split(';').first.trim() case final pair when pair.contains('='))
        pair.substring(0, pair.indexOf('=')): pair.substring(
          pair.indexOf('=') + 1,
        ),
  };

  Duration? _retryAfter(Response<Object?> res) =>
      parseRetryAfter(res.headers.value('retry-after'), _now());

  HermesHttpError _httpError(Response<String> res, String message) {
    final body = _json(res);
    final detail = body is Map ? (body['detail'] ?? body['error']) : null;
    return HermesHttpError(
      res.statusCode ?? 0,
      detail: detail is String ? _cut(detail) : null,
      retryAfter: _retryAfter(res),
      message: message,
    );
  }

  static String _cut(String s) => s.length > 300 ? s.substring(0, 300) : s;

  List<int> _bytes(int n) => List<int>.generate(n, (_) => _random.nextInt(256));

  static String _b64(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  ({String verifier, String challenge}) _pkce() {
    final verifier = _b64(_bytes(32));
    return (
      verifier: verifier,
      challenge: _b64(crypto.sha256.convert(ascii.encode(verifier)).bytes),
    );
  }

  void close() => _dio.close();
}
