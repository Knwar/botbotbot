// SPIKE: phone-style sign-in to Hermes Web Access (native PKCE flow, username/password provider),
// then bot management straight against Hermes: list bots, change a bot's model, refresh, sign out.
//
//   dart run bin/hermes_direct.dart <web-url> <username> <password> [bot] [provider/model]
//
// Only package:crypto (SHA-256 for PKCE).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

List<int> sha256(List<int> b) => crypto.sha256.convert(b).bytes;

late Uri base;
final client = HttpClient();

Future<(int, Map<String, String>, String)> call(String method, String path,
    {Map<String, String>? query, Object? json, String? bearer, String? cookie, bool follow = false}) async {
  final uri = base.replace(path: path, queryParameters: query);
  final req = await client.openUrl(method, uri);
  req.followRedirects = follow;
  req.headers.set('accept', 'application/json');
  if (bearer != null) req.headers.set('authorization', 'Bearer $bearer');
  if (cookie != null && cookie.isNotEmpty) req.headers.set('cookie', cookie);
  if (json != null) {
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(json));
  }
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  final headers = <String, String>{};
  res.headers.forEach((k, v) => headers[k] = v.join('\n'));
  return (res.statusCode, headers, body);
}

String b64url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

void log(String step, Object what) => stdout.writeln('[$step] $what');

Future<void> main(List<String> args) async {
  base = Uri.parse(args[0]);
  final user = args[1], pass = args[2];
  final bot = args.length > 3 ? args[3] : 'scout';
  final model = args.length > 4 ? args[4] : 'meta-ai/muse-spark-1.2';

  // 0. What sign-in does this Hermes offer? (/api/status answers without a session)
  final status = jsonDecode((await call('GET', '/api/status')).$3) as Map;
  log('status', {'version': status['version'], 'auth_providers': status['auth_providers'], 'auth_flows': status['auth_flows']});

  // 1. Native authorize with PKCE (RFC 8252). The loopback redirect is never visited in the password flow.
  final rnd = Random.secure();
  final verifier = b64url(List.generate(32, (_) => rnd.nextInt(256)));
  final challenge = b64url(sha256(ascii.encode(verifier)));
  final state = b64url(List.generate(16, (_) => rnd.nextInt(256)));
  final start = await call('GET', '/auth/native/authorize', query: {
    'provider': 'basic', 'code_challenge': challenge, 'code_challenge_method': 'S256',
    'redirect_uri': 'http://127.0.0.1:9/botbotbot', 'state': state, 'public_host_hop': '1'});
  final cookie = (start.$2['set-cookie'] ?? '').split('\n').map((c) => c.split(';').first.trim()).where((c) => c.contains('=')).join('; ');
  log('authorize', '${start.$1} -> ${start.$2['location']?.split('?').first} (cookies: ${cookie.split('; ').map((c) => c.split('=').first).join(',')})');

  // 2. Username/password; the JSON `next` carries the one-time code.
  final login = await call('POST', '/auth/password-login', json: {'provider': 'basic', 'username': user, 'password': pass, 'next': ''}, cookie: cookie);
  final next = (jsonDecode(login.$3) as Map)['next'] as String;
  final code = Uri.parse(next).queryParameters['code']!;
  log('password-login', '${login.$1} next=${Uri.parse(next).replace(queryParameters: {}).toString()}?code=<${code.length} chars>&state=${Uri.parse(next).queryParameters['state'] == state ? 'matches' : 'MISMATCH'}');

  // 3. Redeem the code with the verifier -> this device's own access + refresh token.
  final tok = await call('POST', '/auth/native/token', json: {'code': code, 'code_verifier': verifier});
  final t = jsonDecode(tok.$3) as Map;
  final access = t['access_token'] as String, refresh = t['refresh_token'] as String?;
  log('token', '${tok.$1} keys=${t.keys.toList()} expires_in=${t['expires_at'] == null ? '?' : (t['expires_at'] as num) - DateTime.now().millisecondsSinceEpoch / 1000}s refresh=${refresh != null}');
  final me = await call('GET', '/api/auth/me', bearer: access);
  log('me', '${me.$1} ${me.$3}');

  // 4. Bots = profiles. No companion in between.
  final profiles = await call('GET', '/api/profiles', bearer: access);
  final list = (jsonDecode(profiles.$3) as Map)['profiles'] as List? ?? jsonDecode(profiles.$3) as List;
  log('profiles', '${profiles.$1} ${list.map((p) => {'name': p['name'], 'model': p['model'], 'provider': p['provider'], 'gateway': p['gateway_running']}).toList()}');

  // 5. Change one bot's model directly.
  final parts = model.split('/');
  final put = await call('PUT', '/api/profiles/$bot/model', query: {'profile': bot}, json: {'provider': parts[0], 'model': parts[1]}, bearer: access);
  log('set model', '${put.$1} ${put.$3}');
  final after = await call('GET', '/api/model/info', query: {'profile': bot}, bearer: access);
  log('model/info', '${after.$1} ${after.$3}');

  // 6. Machine-readable spec?
  final spec = await call('GET', '/openapi.json', bearer: access);
  if (spec.$1 == 200) {
    final s = jsonDecode(spec.$3) as Map;
    final paths = (s['paths'] as Map).keys.toList();
    File('${Directory.systemTemp.path}/hermes-openapi.json').writeAsStringSync(spec.$3);
    log('openapi', '200 openapi=${s['openapi']} title=${s['info']['title']} version=${s['info']['version']} paths=${paths.length} schemas=${(s['components']?['schemas'] as Map?)?.length ?? 0}');
  } else {
    log('openapi', '${spec.$1}');
  }

  // 7. Renew (rotates), then revoke by signing out; the old access token must stop working.
  final ren = await call('POST', '/auth/native/refresh', json: {'refresh_token': refresh, 'provider': 'basic'});
  final r = jsonDecode(ren.$3) as Map;
  log('refresh', '${ren.$1} new access differs=${r['access_token'] != access} new refresh differs=${r['refresh_token'] != refresh}');
  final reuse = await call('POST', '/auth/native/refresh', json: {'refresh_token': refresh, 'provider': 'basic'});
  log('refresh reuse of old refresh token (within the 30 s replay window)', reuse.$1);
  final newAccess = r['access_token'] as String, newRefresh = r['refresh_token'] as String;
  // Logout with the bearer header alone revokes nothing: it reads the session COOKIES, which on
  // the gateway's Webapp carry the gateway's suffix (the same one the PKCE cookie had).
  final bearerOnly = await call('POST', '/auth/logout', bearer: newAccess);
  final stillAlive = await call('GET', '/api/profiles', bearer: newAccess);
  log('logout with bearer only', '${bearerOnly.$1}; token afterwards: ${stillAlive.$1}');
  final gw = cookie.split('=').first.replaceFirst('hermes_session_pkce', '');
  final out = await call('POST', '/auth/logout',
      cookie: 'hermes_session_at$gw=$newAccess; hermes_session_rt$gw=$newRefresh');
  log('logout with cookies hermes_session_at$gw / _rt$gw', out.$1);
  final dead = await call('GET', '/api/profiles', bearer: newAccess);
  log('access token after logout', dead.$1);
  final deadRefresh = await call('POST', '/auth/native/refresh', json: {'refresh_token': newRefresh, 'provider': 'basic'});
  log('refresh token after logout', '${deadRefresh.$1} ${deadRefresh.$3}');
  client.close();
}
