// Hand-written smoke test of the generated client (lib/ is generated; this
// file is not). It checks the wiring: a request goes to the contract's path
// and the response decodes into the generated freezed model.
import 'dart:convert';
import 'dart:typed_data';

import 'package:companion_api/companion_api.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'status': 'ok'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('getHealth calls GET /healthz and decodes Health', () async {
    final adapter = _FakeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://companion.test'))
      ..httpClientAdapter = adapter;

    final health = await CompanionApi(dio).api.getHealth();

    expect(health.status, HealthStatus.ok);
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.uri.path, '/healthz');
  });

  test('Health round-trips through JSON', () {
    final health = Health.fromJson({'status': 'ok'});
    expect(health.toJson(), {'status': 'ok'});
  });

  test('the client reports the contract version', () {
    expect(CompanionApi.apiVersion, '1.0.0');
  });
}
