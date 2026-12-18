import 'package:botbotbot/data/remote/dio_companion_gateway.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/support/fake_adapter.dart';

void main() {
  late FakeAdapter http;
  late DioCompanionGateway gateway;

  setUp(() {
    http = FakeAdapter(
      (o, _) => jsonBody(200, switch (o.path) {
        '/bots/scout/hermes/api/sessions' => {
          'data': [
            {'id': 's1', 'title': 'Pricing ideas'},
          ],
        },
        '/bots/scout/bot-chat' => {'sessionId': 'chat-1'},
        _ => <String, Object?>{},
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://bots.example.com'))
      ..httpClientAdapter = http;
    gateway = DioCompanionGateway(dio);
  });

  test('side chats ask Hermes for chat sessions only, not task runs', () async {
    final sessions = await gateway.listSessions('scout');
    expect(sessions.map((s) => s.id), ['s1']);
    expect(http.requests.single.queryParameters, {
      'source': 'api_server',
      'limit': '100',
    });
  });

  test('openBotChat returns the Bot Chat session id', () async {
    expect(await gateway.openBotChat('scout'), 'chat-1');
    expect(http.requests.single.method, 'POST');
  });
}
