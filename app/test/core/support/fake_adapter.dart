import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A dio adapter that answers from [respond] and records every request, so
/// the interceptors and the SSE client run against the real dio pipeline
/// without a socket.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.respond);

  /// Builds the response to request number `index` (from 0).
  final FutureOr<ResponseBody> Function(RequestOptions options, int index)
  respond;

  final requests = <RequestOptions>[];

  /// The headers each request was sent with (copied, since dio reuses
  /// [RequestOptions] across retries).
  final sentHeaders = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    sentHeaders.add(Map.of(options.headers));
    return respond(options, requests.length - 1);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(
  int status, [
  Object? body,
  Map<String, List<String>> headers = const {},
]) => ResponseBody.fromString(
  body == null ? '' : jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/problem+json'],
    ...headers,
  },
);

DioException connectionError(RequestOptions o) =>
    DioException.connectionError(requestOptions: o, reason: 'refused');

/// A live `text/event-stream` body the test writes to.
class SseBody {
  final controller = StreamController<Uint8List>();
  bool cancelled = false;

  SseBody() {
    controller.onCancel = () => cancelled = true;
  }

  ResponseBody get response => ResponseBody(
    controller.stream,
    200,
    headers: {
      Headers.contentTypeHeader: ['text/event-stream; charset=utf-8'],
    },
  );

  void send(String text) => controller.add(utf8.encode(text));

  Future<void> end() => controller.close();

  void drop() {
    controller.addError(const SocketLikeError());
    unawaited(controller.close());
  }
}

class SocketLikeError implements Exception {
  const SocketLikeError();
}
