import 'package:botbotbot/hermes/chat/hermes_chat_gateway.dart';
import 'package:botbotbot/hermes/hermes_errors.dart';
import 'package:botbotbot/hermes/hermes_machine.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/support/fake_adapter.dart';

void main() {
  late FakeAdapter http;
  late HermesChatGateway gateway;

  setUp(() {
    http = FakeAdapter(
      (o, _) => jsonBody(200, switch (o.path) {
        '/bots/scout/hermes/api/sessions' => {
          'data': [
            {'id': 's1', 'title': 'Pricing ideas'},
          ],
        },
        '/bots/scout/bot-chat' => {'sessionId': 'chat-1'},
        '/bots/scout/sessions/archived' => {
          'sessions': [
            {
              'id': 'old',
              'title': 'Old plans',
              'lastActive': '2026-12-01T10:00:00Z',
            },
          ],
        },
        '/bots/scout/hermes/api/sessions/s1' => {
          'session': {'id': 's1', 'title': 'Renamed', 'pinned': true},
        },
        _ => <String, Object?>{},
      }),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://bots.example.com'))
      ..httpClientAdapter = http;
    final machine = HermesMachine(
      address: 'https://bots.example.com',
      connect: (uri) async => throw const HermesUnreachable('no socket'),
    );
    addTearDown(machine.close);
    gateway = HermesChatGateway(machine.context, dio);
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

  test('a side chat is changed with PATCH, only the fields given', () async {
    final s = await gateway.updateSession('scout', 's1', pinned: true);
    expect(s.pinned, isTrue);
    expect(s.title, 'Renamed');
    final r = http.requests.single;
    expect(r.method, 'PATCH');
    expect(r.path, '/bots/scout/hermes/api/sessions/s1');
    expect(r.data, {'pinned': true});
  });

  test('a side chat is deleted with DELETE', () async {
    await gateway.deleteSession('scout', 's1');
    expect(http.requests.single.method, 'DELETE');
    expect(http.requests.single.path, '/bots/scout/hermes/api/sessions/s1');
  });

  test('archived chats come from their own call', () async {
    final list = await gateway.listArchivedSessions('scout');
    expect(list.single.id, 'old');
    expect(list.single.archived, isTrue);
    expect(list.single.lastActive, DateTime.utc(2026, 12, 1, 10));
  });

  test('a session lists its sidebar flags', () {
    final s = sessionFromJson({
      'id': 'x',
      'pinned': true,
      'archived': false,
      'last_active': 1765000000,
    })!;
    expect(s.pinned, isTrue);
    expect(s.archived, isFalse);
    expect(s.lastActive, isNotNull);
  });
}
