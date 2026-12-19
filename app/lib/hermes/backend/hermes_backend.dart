import 'dart:async';

import '../rest/hermes_rest.dart';
import '../socket/hermes_socket.dart';
import 'hermes_route_table.dart';

/// What a handler gets to answer a contract call: the machine's REST client
/// and its shared socket, a small cache, and the clock.
class HermesContext {
  HermesContext({
    required this.address,
    required this.rest,
    required this.socket,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  /// The machine's Web Access address.
  final String address;
  final HermesRest rest;
  final HermesSocket socket;
  final DateTime Function() now;

  /// Values handlers keep between calls (per machine, for the app's life).
  final cache = HermesCache();
}

/// A tiny time-bounded cache, keyed by string.
class HermesCache {
  final _values = <String, ({DateTime at, Object? value})>{};
  final _loading = <String, Future<Object?>>{};

  /// The value under [key] if younger than [maxAge]; else [load]s it (one
  /// load at a time per key) and keeps it.
  Future<T> get<T>(
    String key,
    Duration maxAge,
    Future<T> Function() load, {
    DateTime Function() now = DateTime.now,
  }) async {
    final hit = _values[key];
    if (hit != null && now().difference(hit.at) < maxAge) return hit.value as T;
    final loading = _loading[key];
    if (loading != null) return await loading as T;
    final future = load();
    _loading[key] = future;
    try {
      final value = await future;
      _values[key] = (at: now(), value: value);
      return value;
    } finally {
      _loading.remove(key)?.ignore();
    }
  }

  void put(
    String key,
    Object? value, {
    DateTime Function() now = DateTime.now,
  }) => _values[key] = (at: now(), value: value);

  T? peek<T>(String key) => _values[key]?.value as T?;

  void remove(String key) => _values.remove(key);

  /// Drops every key starting with [prefix].
  void removePrefix(String prefix) =>
      _values.removeWhere((k, _) => k.startsWith(prefix));
}

/// A contract call, as a handler sees it.
class HermesRequest {
  const HermesRequest({
    required this.route,
    required this.params,
    required this.query,
    required this.headers,
    required this.correlationId,
    this.body,
    this.bodyBytes = const [],
  });

  final ContractRoute route;

  /// The path template's `{name}`s.
  final Map<String, String> params;

  /// Every query parameter's values.
  final Map<String, List<String>> query;
  final Map<String, String> headers;
  final String correlationId;

  /// The decoded JSON body (null when there is none or it is not JSON).
  final Object? body;
  final List<int> bodyBytes;

  /// The path parameter [name] (it is always there: the template matched).
  String param(String name) => params[name]!;

  /// The first value of query parameter [name].
  String? queryParam(String name) => query[name]?.firstOrNull;

  /// The body as a JSON object; a [HermesProblem] 400 otherwise.
  Map<String, Object?> get jsonBody {
    final b = body;
    if (b is Map) return b.cast<String, Object?>();
    throw const HermesProblem(
      400,
      'validation_failed',
      'the body must be a JSON object',
    );
  }
}

/// A handler's answer: JSON (the contract's response schema), bytes, or
/// nothing.
class HermesResponse {
  const HermesResponse._(
    this.status, {
    this.json,
    this.bytes,
    this.contentType,
  });

  /// [body] as JSON (it must match the contract's schema for the route).
  const HermesResponse.json(Object? body, {int status = 200})
    : this._(status, json: body, contentType: 'application/json');

  const HermesResponse.bytes(List<int> body, {required String contentType})
    : this._(200, bytes: body, contentType: contentType);

  const HermesResponse.noContent() : this._(204);

  final int status;
  final Object? json;
  final List<int>? bytes;
  final String? contentType;
}

/// Answers one contract call by calling Hermes. Throw a [HermesProblem] for
/// a refusal of your own; [HermesException]s from [HermesRest] and
/// [HermesSocket] are mapped for you (README.md, "Errors").
typedef HermesHandler = Future<HermesResponse> Function(
  HermesContext ctx,
  HermesRequest req,
);

/// A problem answer (RFC 9457, the contract's `Problem`) a handler gives on
/// purpose.
class HermesProblem implements Exception {
  const HermesProblem(this.status, this.code, [this.detail, this.retryAfter]);

  final int status;

  /// The contract's snake_case `code` (`not_found`, `validation_failed`).
  final String code;
  final String? detail;
  final Duration? retryAfter;

  /// The code of a call the app does not answer from Hermes yet.
  static const notMovedYet = 'not_moved_yet';

  @override
  String toString() =>
      'HermesProblem($status, $code${detail == null ? '' : ', $detail'})';
}
