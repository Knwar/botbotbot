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
      jsonEncode({'sessionId': 's1'}),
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
  test(
    'openBotChat calls POST /bots/{id}/bot-chat and decodes BotChatRef',
    () async {
      final adapter = _FakeAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://machine.test'))
        ..httpClientAdapter = adapter;

      final ref = await CompanionApi(dio).api.openBotChat(id: 'scout');

      expect(ref.sessionId, 's1');
      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.uri.path, '/bots/scout/bot-chat');
    },
  );

  test('BotChatRef round-trips through JSON', () {
    final ref = BotChatRef.fromJson({'sessionId': 's1'});
    expect(ref.toJson(), {'sessionId': 's1'});
  });

  test('the client reports the contract version', () {
    expect(CompanionApi.apiVersion, '2.0.0');
  });
}
