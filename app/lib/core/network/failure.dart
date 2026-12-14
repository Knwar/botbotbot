import 'dart:io' show HttpDate, HttpException;

import 'package:dio/dio.dart';

/// What went wrong with a call to the companion, in terms the app can act on
/// (spec §8 "core/"). Repositories turn every error into one of these, so the
/// UI never sees a raw exception.
sealed class Failure implements Exception {
  const Failure({this.code, this.detail, this.correlationId});

  /// The problem+json `code`, when the companion sent one.
  final String? code;

  /// The problem+json `detail` (for logs, not for display).
  final String? detail;

  /// The companion's `correlationId`, to find the request in its logs.
  final String? correlationId;

  /// Maps any error thrown by a call to a [Failure].
  static Failure from(Object error, {DateTime? now}) => switch (error) {
    final Failure f => f,
    final DioException e => _fromDio(e, now ?? DateTime.now()),
    _ => Unknown(detail: error.toString()),
  };

  @override
  String toString() =>
      '$runtimeType(${[if (code != null) 'code: $code', if (detail != null) 'detail: $detail', if (correlationId != null) 'correlationId: $correlationId'].join(', ')})';
}

/// 401: the token is missing or not accepted.
final class Unauthorized extends Failure {
  const Unauthorized({super.code, super.detail, super.correlationId});
}

/// 401 `device_revoked`: this phone was removed; go back to pairing.
final class Revoked extends Failure {
  const Revoked({super.code, super.detail, super.correlationId});
}

/// No connection to the companion (no network, DNS, TLS or a timeout).
final class Offline extends Failure {
  const Offline({super.detail});
}

/// 429, or a 503 that carries `Retry-After` (`hermes_busy`,
/// `hermes_unavailable` at boot): try again after [retryAfter].
final class Busy extends Failure {
  const Busy({this.retryAfter, super.code, super.detail, super.correlationId});

  /// How long to wait, when the server said; null for a bare 429.
  final Duration? retryAfter;

  @override
  String toString() => 'Busy(retryAfter: $retryAfter, code: $code)';
}

/// 409 `already_resolved`.
final class AlreadyResolved extends Failure {
  const AlreadyResolved({super.code, super.detail, super.correlationId});
}

/// 410 `expired`.
final class Expired extends Failure {
  const Expired({super.code, super.detail, super.correlationId});
}

/// 422 `unanswerable`: the item has no answer route.
final class Unanswerable extends Failure {
  const Unanswerable({super.code, super.detail, super.correlationId});
}

/// 502, a 503 without `Retry-After`, or 504.
final class ServerUnavailable extends Failure {
  const ServerUnavailable({
    this.statusCode,
    super.code,
    super.detail,
    super.correlationId,
  });

  final int? statusCode;
}

/// The companion speaks an API this app does not (`apiVersion` ≠ 1, or it
/// requires a newer app).
final class IncompatibleServer extends Failure {
  const IncompatibleServer({super.code, super.detail, super.correlationId});
}

/// Anything else.
final class Unknown extends Failure {
  const Unknown({
    this.statusCode,
    super.code,
    super.detail,
    super.correlationId,
  });

  final int? statusCode;
}

const _incompatibleCodes = {
  'incompatible_server',
  'unsupported_api_version',
  'app_update_required',
};

Failure _fromDio(DioException e, DateTime now) {
  if (e.error case final Failure f) return f;
  final response = e.response;
  if (response == null) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError ||
      DioExceptionType.badCertificate => Offline(detail: e.message),
      _ => Unknown(detail: e.message ?? e.error?.toString()),
    };
  }
  return failureFromResponse(
    statusCode: response.statusCode ?? 0,
    headers: response.headers,
    body: response.data,
    now: now,
  );
}

/// Maps an HTTP error response (RFC 9457 problem+json, spec §4) to a
/// [Failure]. Also used by the SSE client, which reads raw responses.
Failure failureFromResponse({
  required int statusCode,
  required Headers headers,
  Object? body,
  DateTime? now,
}) {
  final problem = body is Map ? body : const <Object?, Object?>{};
  final code = problem['code'] is String ? problem['code'] as String : null;
  final detail = problem['detail'] is String
      ? problem['detail'] as String
      : null;
  final correlationId = problem['correlationId'] is String
      ? problem['correlationId'] as String
      : headers.value('x-correlation-id');
  final retryAfter =
      parseRetryAfter(headers.value('retry-after'), now ?? DateTime.now()) ??
      _bodyRetryAfter(problem['retryAfter']);

  if (code != null && _incompatibleCodes.contains(code)) {
    return IncompatibleServer(
      code: code,
      detail: detail,
      correlationId: correlationId,
    );
  }
  return switch (statusCode) {
    401 when code == 'device_revoked' => Revoked(
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    401 => Unauthorized(
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    409 when code == null || code == 'already_resolved' => AlreadyResolved(
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    410 => Expired(code: code, detail: detail, correlationId: correlationId),
    422 when code == 'unanswerable' => Unanswerable(
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    426 => IncompatibleServer(
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    429 => Busy(
      retryAfter: retryAfter,
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    503 when retryAfter != null => Busy(
      retryAfter: retryAfter,
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    502 || 503 || 504 => ServerUnavailable(
      statusCode: statusCode,
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
    _ => Unknown(
      statusCode: statusCode,
      code: code,
      detail: detail,
      correlationId: correlationId,
    ),
  };
}

/// Parses a `Retry-After` header: delta-seconds or an HTTP-date (RFC 9110
/// §10.2.3). A date in the past gives [Duration.zero]; garbage gives null.
Duration? parseRetryAfter(String? value, DateTime now) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final seconds = int.tryParse(trimmed);
  if (seconds != null) return seconds < 0 ? null : Duration(seconds: seconds);
  try {
    final at = HttpDate.parse(trimmed);
    final wait = at.difference(now);
    return wait.isNegative ? Duration.zero : wait;
  } on FormatException {
    return null;
  } on HttpException {
    return null;
  }
}

Duration? _bodyRetryAfter(Object? value) => switch (value) {
  final int s when s >= 0 => Duration(seconds: s),
  final double s when s >= 0 => Duration(milliseconds: (s * 1000).round()),
  _ => null,
};
