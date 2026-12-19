import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/network/backoff.dart' show randomUuid;
import '../hermes_errors.dart';
import 'contract_routes.g.dart';
import 'hermes_backend.dart';
import 'hermes_route_table.dart';
import 'moved_handlers.dart';

/// Answers the app's own contract (`app/contract/app.v1.yaml`, the
/// generated `companion_api` client) inside the app, by calling Hermes
/// directly.
///
/// Installed as the `HttpClientAdapter` of `apiDioProvider` for a
/// Hermes machine: nothing leaves the phone as a contract call. Each call is
/// matched to its contract route and handed to the handler in
/// [movedHandlers]; every contract route has one (a test checks). A route
/// with none would answer 501 `not_moved_yet` in the contract's problem
/// shape, so screens show their error state.
/// Hermes failures map to problems as README.md ("Errors") describes; no
/// answer from Hermes is a connection error, as for an unreachable server.
class HermesBackendAdapter implements HttpClientAdapter {
  HermesBackendAdapter({
    required this._context,
    Map<String, HermesHandler>? handlers,
    Iterable<ContractRoute> routes = contractRoutes,
  }) : _handlers = handlers ?? movedHandlers,
       _table = HermesRouteTable(routes);

  final FutureOr<HermesContext> Function() _context;
  final Map<String, HermesHandler> _handlers;
  final HermesRouteTable _table;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final correlationId =
        _header(options.headers, 'x-correlation-id') ?? randomUuid();
    final path = _relativePath(options);
    final lookup = _table.lookup(options.method, path);
    final match = switch (lookup) {
      RouteFound(:final match) => match,
      RouteWrongMethod() => null,
      RouteUnknown() => null,
    };
    if (match == null) {
      return problemBody(
        lookup is RouteWrongMethod
            ? const HermesProblem(405, 'method_not_allowed')
            : HermesProblem(404, 'not_found', '${options.method} $path'),
        correlationId,
      );
    }
    final handler = _handlers[match.route.key];
    if (handler == null) {
      // Drain the body so the sender is not left waiting.
      await requestStream?.drain<void>();
      return problemBody(
        HermesProblem(
          501,
          HermesProblem.notMovedYet,
          '${match.route.operationId} (${match.route.key}) is not answered '
          'from Hermes yet',
        ),
        correlationId,
      );
    }
    final bytes = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
    }
    final request = HermesRequest(
      route: match.route,
      params: match.params,
      query: options.uri.queryParametersAll,
      headers: {
        for (final e in options.headers.entries)
          e.key.toLowerCase(): '${e.value}',
      },
      correlationId: correlationId,
      body: _decode(bytes, options.contentType),
      bodyBytes: bytes,
    );
    try {
      final res = await handler(await _context(), request);
      return _responseBody(res, correlationId);
    } on Object catch (e) {
      final problem = problemOf(e);
      if (problem == null) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: e,
          message: e is HermesException ? e.message : '$e',
        );
      }
      return problemBody(problem, correlationId);
    }
  }

  /// The problem a failure answers with; null when it is "no answer from
  /// Hermes" (a connection error, like an unreachable server).
  static HermesProblem? problemOf(Object e) => switch (e) {
    final HermesProblem p => p,
    HermesUnreachable() => null,
    HermesSignedOut() => const HermesProblem(
      401,
      'hermes_signed_out',
      'Hermes no longer accepts this sign-in',
    ),
    HermesTimeout(:final message) => HermesProblem(
      504,
      'hermes_timeout',
      message,
    ),
    HermesSocketClosed(:final message) => HermesProblem(
      503,
      'hermes_unavailable',
      message,
    ),
    HermesHttpError(:final status, :final detail, :final retryAfter) =>
      switch (status) {
        400 || 422 => HermesProblem(400, 'validation_failed', detail),
        403 => HermesProblem(403, 'hermes_forbidden', detail),
        404 => HermesProblem(404, 'not_found', detail),
        409 => HermesProblem(409, 'conflict', detail),
        413 => HermesProblem(413, 'too_large', detail),
        429 => HermesProblem(429, 'rate_limited', detail, retryAfter),
        503 => HermesProblem(503, 'hermes_unavailable', detail, retryAfter),
        _ => HermesProblem(
          502,
          'hermes_error',
          detail ?? 'Hermes answered $status',
        ),
      },
    HermesRpcError(:final code, :final message) => HermesProblem(
      502,
      'hermes_error',
      '$message ($code)',
    ),
    final HermesException h => HermesProblem(502, 'hermes_error', h.message),
    _ => HermesProblem(500, 'internal_error', '$e'),
  };

  /// The contract's problem document for [p].
  static ResponseBody problemBody(HermesProblem p, String correlationId) {
    final retry = p.retryAfter;
    return ResponseBody.fromString(
      jsonEncode({
        'type': 'urn:botbotbot:problem:${p.code}',
        'title': _titles[p.status] ?? 'Error',
        'status': p.status,
        'code': p.code,
        'detail': ?p.detail,
        'correlationId': correlationId,
        'retryAfter': ?retry?.inSeconds,
      }),
      p.status,
      headers: {
        Headers.contentTypeHeader: ['application/problem+json'],
        'x-correlation-id': [correlationId],
        'retry-after': ?(retry == null ? null : ['${retry.inSeconds}']),
      },
    );
  }

  static ResponseBody _responseBody(HermesResponse r, String correlationId) {
    final headers = {
      Headers.contentTypeHeader: ?(r.contentType == null
          ? null
          : [r.contentType!]),
      'x-correlation-id': [correlationId],
    };
    final bytes = r.bytes;
    if (bytes != null) {
      return ResponseBody.fromBytes(bytes, r.status, headers: headers);
    }
    if (r.status == 204) {
      return ResponseBody.fromString('', 204, headers: headers);
    }
    return ResponseBody.fromString(
      jsonEncode(wholeNumbersAsInts(r.json)),
      r.status,
      headers: headers,
    );
  }

  static const _titles = {
    400: 'Bad Request',
    401: 'Unauthorized',
    403: 'Forbidden',
    404: 'Not Found',
    405: 'Method Not Allowed',
    409: 'Conflict',
    413: 'Content Too Large',
    429: 'Too Many Requests',
    500: 'Internal Server Error',
    501: 'Not Implemented',
    502: 'Bad Gateway',
    503: 'Service Unavailable',
    504: 'Gateway Timeout',
  };

  /// The request's path below the machine address (which may carry a path
  /// prefix of its own).
  static String _relativePath(RequestOptions options) {
    final base = Uri.parse(options.baseUrl).path
        .replaceFirst(RegExp(r'/+$'), '');
    final path = options.uri.path;
    final rel = base.isNotEmpty && path.startsWith(base)
        ? path.substring(base.length)
        : path;
    return rel.isEmpty ? '/' : rel;
  }

  static Object? _decode(List<int> bytes, String? contentType) {
    if (bytes.isEmpty) return null;
    final type = contentType ?? '';
    if (type.isNotEmpty && !type.contains('json')) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
  }

  static String? _header(Map<String, Object?> headers, String name) {
    for (final e in headers.entries) {
      if (e.key.toLowerCase() == name && e.value != null) return '${e.value}';
    }
    return null;
  }

  @override
  void close({bool force = false}) {}
}

/// [json] with every whole, finite double as an int (`12.0` as `12`).
///
/// Hermes (Python) often sends counts and seconds as floats; the generated
/// client reads an `integer` field with `as int`, which a `12.0` fails. A
/// `number` field is a `num` there, so it takes either.
Object? wholeNumbersAsInts(Object? json) => switch (json) {
  final double d when d.isFinite && d == d.truncateToDouble() => d.toInt(),
  final Map<Object?, Object?> m => {
    for (final e in m.entries) e.key: wholeNumbersAsInts(e.value),
  },
  final List<Object?> l => [for (final v in l) wholeNumbersAsInts(v)],
  _ => json,
};
