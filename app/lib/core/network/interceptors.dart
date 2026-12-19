import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../auth/device_token_store.dart';
import 'backoff.dart';
import 'failure.dart';

/// `RequestOptions.extra` keys understood by the interceptors. They are
/// plain strings so any dio client (the generated one included) can set them.
abstract final class NetExtra {
  /// `true`: send no `Authorization` header (e.g. `POST /pair`, `/health`).
  static const skipAuth = 'bbb.skipAuth';

  /// The `Idempotency-Key` to send, taken from the outbox row (spec §8).
  static const idempotencyKey = 'bbb.idempotencyKey';

  /// `true`: never retry this request (streams retry on their own).
  static const noRetry = 'bbb.noRetry';

  static const _attempt = 'bbb.retryAttempt';
}

abstract final class NetHeaders {
  static const authorization = 'Authorization';
  static const correlationId = 'X-Correlation-Id';
  static const idempotencyKey = 'Idempotency-Key';
}

/// Adds `Authorization: Bearer <token>`, read from secure storage on every
/// request (so a cleared token stops being sent at once).
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokens);

  final DeviceTokenStore _tokens;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[NetExtra.skipAuth] != true) {
      final token = await _tokens.read();
      if (token != null) {
        options.headers[NetHeaders.authorization] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}

/// Adds an `X-Correlation-Id` (spec §4) unless the caller set one. A retry
/// keeps the first attempt's ID.
class CorrelationIdInterceptor extends Interceptor {
  CorrelationIdInterceptor({String Function()? newId})
    : _newId = newId ?? randomUuid;

  final String Function() _newId;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent(NetHeaders.correlationId, _newId);
    handler.next(options);
  }
}

/// Sends an `Idempotency-Key` on run creation (`POST …/v1/runs`, spec §8).
///
/// The key comes from `extra[NetExtra.idempotencyKey]` (the outbox row's
/// key, so a replay after an app kill reuses it). A run creation without one
/// gets a fresh key, which every retry of that request then reuses. Any other
/// request given a key in `extra` sends it too.
class IdempotencyKeyInterceptor extends Interceptor {
  IdempotencyKeyInterceptor({String Function()? newKey})
    : _newKey = newKey ?? randomUuid;

  final String Function() _newKey;

  static final _runCreate = RegExp(r'(^|/)v1/runs/?$');

  /// Whether [options] creates a run.
  static bool isRunCreation(RequestOptions options) =>
      options.method.toUpperCase() == 'POST' &&
      _runCreate.hasMatch(options.uri.path);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final given = options.extra[NetExtra.idempotencyKey];
    if (given is String && given.isNotEmpty) {
      options.headers[NetHeaders.idempotencyKey] = given;
    } else if (isRunCreation(options) &&
        options.headers[NetHeaders.idempotencyKey] == null) {
      final key = _newKey();
      options.extra[NetExtra.idempotencyKey] = key;
      options.headers[NetHeaders.idempotencyKey] = key;
    }
    handler.next(options);
  }
}

/// Retries with exponential backoff and jitter, **only** idempotent calls:
/// GET, HEAD, PUT, and POSTs that carry an `Idempotency-Key` (spec §8).
///
/// It retries connection failures, timeouts, 502, 504 and a 503 without
/// `Retry-After`. A [Busy] answer (429, or 503 with `Retry-After`) is not
/// retried here: the sync engine queues the item until `Retry-After`.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this._dio,
    this.maxRetries = 3,
    Backoff? backoff,
    Future<void> Function(Duration)? sleep,
  }) : _backoff =
           backoff ??
           Backoff(
             base: const Duration(milliseconds: 400),
             cap: const Duration(seconds: 8),
           ),
       _sleep = sleep ?? Future<void>.delayed;

  final Dio _dio;
  final int maxRetries;
  final Backoff _backoff;
  final Future<void> Function(Duration) _sleep;

  static const _idempotentMethods = {'GET', 'HEAD', 'PUT'};

  /// Whether [options] may be sent twice without a second effect.
  static bool isIdempotent(RequestOptions options) {
    final method = options.method.toUpperCase();
    if (_idempotentMethods.contains(method)) return true;
    if (method != 'POST') return false;
    final key = options.headers[NetHeaders.idempotencyKey];
    return key is String && key.isNotEmpty;
  }

  /// Whether [err] is a transient failure worth another try.
  static bool isTransient(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        return Failure.from(err) is ServerUnavailable;
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        return false;
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[NetExtra._attempt] as int?) ?? 0;
    final retry =
        attempt < maxRetries &&
        options.extra[NetExtra.noRetry] != true &&
        options.data is! Stream &&
        isIdempotent(options) &&
        isTransient(err);
    if (!retry) return handler.next(err);

    await _sleep(_backoff.delay(attempt));
    if (options.cancelToken?.isCancelled ?? false) return handler.next(err);
    options.extra[NetExtra._attempt] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// Puts a [Failure] in every [DioException.error], so callers can catch a
/// `DioException` and read `Failure.from(e)` (or `e.error as Failure`).
/// Add it last.
class FailureInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is Failure) return handler.next(err);
    handler.next(err.copyWith(error: Failure.from(err)));
  }
}

/// Calls [onLost] when the companion refuses the device token (401
/// `unauthorized` or `device_revoked`), so the app goes back to pairing
/// whichever call noticed first. Add it after [FailureInterceptor].
class AuthLostInterceptor extends Interceptor {
  AuthLostInterceptor(this._onLost);

  final void Function({required bool revoked}) _onLost;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final failure = Failure.from(err);
    if (failure is Revoked) {
      _onLost(revoked: true);
    } else if (failure is Unauthorized &&
        err.requestOptions.extra[NetExtra.skipAuth] != true) {
      _onLost(revoked: false);
    }
    handler.next(err);
  }
}

/// Builds the dio used for every companion call (generated client and SSE
/// alike): auth, correlation ID, idempotency key, retry, failure mapping,
/// and network logging (without the token) when [logNetwork] is set.
/// [onAuthLost] hears about a refused token. Without [tokens] no
/// `Authorization` is added (a Hermes machine's [adapter] answers in the app
/// and signs in to Hermes itself).
Dio createCompanionDio({
  required String baseUrl,
  required DeviceTokenStore? tokens,
  void Function({required bool revoked})? onAuthLost,
  bool logNetwork = false,
  void Function(Object)? log,
  HttpClientAdapter? adapter,
  Backoff? retryBackoff,
  Future<void> Function(Duration)? sleep,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;
  dio.interceptors.addAll([
    CorrelationIdInterceptor(),
    IdempotencyKeyInterceptor(),
    ?(tokens == null ? null : AuthInterceptor(tokens)),
    if (logNetwork)
      LogInterceptor(
        requestHeader: false,
        responseHeader: false,
        logPrint: log ?? (o) => debugPrint('$o'),
      ),
    RetryInterceptor(dio: dio, backoff: retryBackoff, sleep: sleep),
    FailureInterceptor(),
    if (onAuthLost != null) AuthLostInterceptor(onAuthLost),
  ]);
  return dio;
}
