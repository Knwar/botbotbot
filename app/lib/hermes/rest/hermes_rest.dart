import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/network/failure.dart' show parseRetryAfter;
import '../auth/hermes_credential.dart';
import '../auth/hermes_sign_in.dart';
import '../hermes_errors.dart';

/// The main bot's id in the app's contract; it is Hermes's default profile.
const defaultBotId = 'default';

/// The dashboard API (`/api/*`) of one Hermes machine, signed in as this
/// phone.
///
/// - Every request carries the machine's access token, renewed a minute
///   before it expires; a 401 renews once and retries.
/// - When renewing fails (Hermes ended the sign-in), [onSignedOut] runs once
///   per lost sign-in and the call throws [HermesSignedOut].
/// - `bot:` adds `?profile=<bot>` (Hermes's per-profile scope; `default` is
///   the default profile).
/// - Errors are [HermesException]s: [HermesHttpError] (with Hermes's
///   `detail`), [HermesUnreachable], [HermesSignedOut].
class HermesRest {
  HermesRest({
    required this.address,
    required this.credentials,
    required this.signIn,
    this.onSignedOut,
    HttpClientAdapter? adapter,
    DateTime Function()? now,
    bool logNetwork = false,
  }) : _now = now ?? DateTime.now,
       dio = Dio(
         BaseOptions(
           baseUrl: address,
           connectTimeout: const Duration(seconds: 10),
           sendTimeout: const Duration(seconds: 20),
           receiveTimeout: const Duration(seconds: 45),
           headers: {'accept': 'application/json'},
         ),
       ) {
    if (adapter != null) dio.httpClientAdapter = adapter;
    dio.interceptors.add(_AuthInterceptor(this));
    if (logNetwork) {
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          logPrint: (o) => debugPrint('$o'),
        ),
      );
    }
  }

  /// The machine's Web Access address.
  final String address;
  final HermesCredentialStore credentials;
  final HermesSignIn signIn;

  /// Hermes no longer accepts this phone's sign-in (and renewing failed).
  final void Function()? onSignedOut;

  /// The raw client (auth included). Prefer the typed calls below.
  final Dio dio;
  final DateTime Function() _now;

  Future<bool>? _renewing;
  bool _signedOutReported = false;

  /// The current access token, renewed first when it is about to expire.
  /// Null when this phone is not signed in to the machine.
  Future<String?> accessToken() async {
    var c = await credentials.read();
    if (c == null) return null;
    if (c.needsRenewal(_now())) {
      await renew();
      c = await credentials.read();
    }
    return c?.accessToken;
  }

  /// Renews the sign-in (one renewal at a time). True when there are new
  /// tokens. A refused renewal reports [onSignedOut].
  Future<bool> renew() =>
      _renewing ??= _renewOnce().whenComplete(() => _renewing = null);

  Future<bool> _renewOnce() async {
    final c = await credentials.read();
    if (c == null) return false;
    if (!c.renewable) {
      _signedOut();
      return false;
    }
    try {
      await credentials.write(await signIn.renew(c));
      _signedOutReported = false;
      return true;
    } on HermesSignedOut {
      _signedOut();
      return false;
    } on HermesException {
      // Unreachable or Hermes trouble: keep the sign-in, try again later.
      return false;
    }
  }

  /// Tells the app once that the sign-in is gone.
  void _signedOut() {
    if (_signedOutReported) return;
    _signedOutReported = true;
    onSignedOut?.call();
  }

  /// Reported by [HermesSocket] when Hermes refuses the socket's token and
  /// renewing does not help.
  void reportSignedOut() => _signedOut();

  Future<Object?> get(
    String path, {
    String? bot,
    Map<String, Object?>? query,
    Duration? timeout,
  }) => send('GET', path, bot: bot, query: query, timeout: timeout);

  Future<Object?> post(
    String path, {
    String? bot,
    Map<String, Object?>? query,
    Object? body,
    Duration? timeout,
  }) =>
      send('POST', path, bot: bot, query: query, body: body, timeout: timeout);

  Future<Object?> put(
    String path, {
    String? bot,
    Map<String, Object?>? query,
    Object? body,
  }) => send('PUT', path, bot: bot, query: query, body: body);

  Future<Object?> patch(
    String path, {
    String? bot,
    Map<String, Object?>? query,
    Object? body,
  }) => send('PATCH', path, bot: bot, query: query, body: body);

  Future<Object?> delete(
    String path, {
    String? bot,
    Map<String, Object?>? query,
    Object? body,
  }) => send('DELETE', path, bot: bot, query: query, body: body);

  /// Any call; the decoded JSON answer (null for an empty one).
  Future<Object?> send(
    String method,
    String path, {
    String? bot,
    Map<String, Object?>? query,
    Object? body,
    Duration? timeout,
  }) async {
    final res = await _request<Object?>(
      method,
      path,
      bot: bot,
      query: query,
      body: body,
      timeout: timeout,
      type: ResponseType.json,
    );
    return res.data;
  }

  /// The status code only, for probing whether a route exists (no throw on
  /// an HTTP error; [HermesUnreachable] and [HermesSignedOut] still throw).
  Future<int> probe(String path, {String? bot, Map<String, Object?>? query}) =>
      _request<Object?>(
        'GET',
        path,
        bot: bot,
        query: query,
        type: ResponseType.plain,
        anyStatus: true,
      ).then((r) => r.statusCode ?? 0);

  Future<Response<T>> _request<T>(
    String method,
    String path, {
    required ResponseType type,
    String? bot,
    Map<String, Object?>? query,
    Object? body,
    Duration? timeout,
    bool anyStatus = false,
  }) async {
    try {
      return await dio.request<T>(
        path,
        queryParameters: {...?query, 'profile': ?bot},
        data: body,
        options: Options(
          method: method,
          responseType: type,
          receiveTimeout: timeout,
          contentType: body == null ? null : Headers.jsonContentType,
          validateStatus: anyStatus
              ? (s) => s != null && s != 401
              : (s) => s != null && s >= 200 && s < 300,
        ),
      );
    } on DioException catch (e) {
      final err = errorOf(e, _now());
      if (err is HermesHttpError && err.status == 401) {
        // Refused even after renewing: signed out. Renewing that failed for
        // another reason (no answer) leaves the sign-in for the next call.
        throw _signedOutReported
            ? const HermesSignedOut('Hermes ended this sign-in')
            : const HermesUnreachable('could not renew the sign-in');
      }
      throw err;
    }
  }

  /// Maps a dio failure of a dashboard call.
  static HermesException errorOf(DioException e, DateTime now) {
    if (e.error case final HermesException h) return h;
    final res = e.response;
    if (res == null) {
      return switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => HermesTimeout(
          e.message ?? e.type.name,
        ),
        _ => HermesUnreachable(e.message ?? e.type.name),
      };
    }
    final status = res.statusCode ?? 0;
    final data = res.data;
    final detail = data is Map ? (data['detail'] ?? data['error']) : null;
    final call = '${res.requestOptions.method} ${res.requestOptions.path}';
    return HermesHttpError(
      status,
      detail: switch (detail) {
        final String s => s.length > 300 ? s.substring(0, 300) : s,
        // FastAPI validation errors: a list of {loc, msg}.
        final List<Object?> l when l.isNotEmpty => '${l.first}',
        _ => null,
      },
      retryAfter: parseRetryAfter(res.headers.value('retry-after'), now),
      message: call,
    );
  }

  void close() => dio.close();
}

/// Bearer on every request; one renewal and retry on a 401.
class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._rest);

  final HermesRest _rest;
  static const _retried = 'hermes.retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _rest.accessToken();
    if (token == null) {
      return handler.reject(
        DioException(
          requestOptions: options,
          error: const HermesSignedOut('not signed in to this machine'),
        ),
      );
    }
    options.headers['authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra[_retried] == true) {
      if (err.response?.statusCode == 401) _rest._signedOut();
      return handler.next(err);
    }
    if (!await _rest.renew()) return handler.next(err);
    options.extra[_retried] = true;
    final token = (await _rest.credentials.read())?.accessToken;
    if (token != null) options.headers['authorization'] = 'Bearer $token';
    try {
      handler.resolve(await _rest.dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) _rest._signedOut();
      handler.next(e);
    }
  }
}
