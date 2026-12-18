import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/providers.dart';
import 'package:botbotbot/data/sync/sync_engine.dart';
import 'package:botbotbot/features/bots/application/bots_providers.dart';
import 'package:botbotbot/features/inbox/application/inbox_source.dart';
import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../data/support/fakes.dart';
import 'tasks/task_test_support.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = memoryDatabase();
    final engine = SyncEngine(db: db, gateway: FakeGateway(), serverId: 's1');
    await engine.servers.upsertSession(
      const Session(
        id: 'bot-chat',
        botId: 'scout',
        isMain: true,
        pinned: false,
        archived: false,
      ),
    );
    container = ProviderContainer(
      overrides: [
        syncEngineProvider.overrideWithValue(engine),
        activityProvider.overrideWith(
          (ref) async => api.Activity.fromJson({
            'running': <Object>[],
            'upNext': <Object>[],
            'recent': <Object>[],
            'webhookRuns': <Object>[],
          }),
        ),
        tasksProvider.overrideWith(
          (ref, botId) async => [
            api.Task.fromJson(
              taskJson(
                id: 'j1',
                botId: 'scout',
                name: 'Release watch',
                chatSessionId: 'follow-up',
              ),
            ),
          ],
        ),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<InboxSource> sourceOf(String? sessionId) async {
    // Let activity and tasks load first, as on screen.
    await container.read(activityProvider.future);
    await container.read(tasksProvider('scout').future);
    return container.read(
      inboxSourceProvider((botId: 'scout', sessionId: sessionId)).future,
    );
  }

  test('the Bot Chat, a side chat, and a task\'s follow-up chat', () async {
    final chat = await sourceOf('bot-chat');
    expect(chat.place, InboxPlace.botChat);
    expect(chat.route, '/bots/scout');

    final side = await sourceOf('other');
    expect(side.place, InboxPlace.sideChat);
    expect(side.route, '/bots/scout?session=other');

    final task = await sourceOf('follow-up');
    expect((task.place, task.taskName), (InboxPlace.task, 'Release watch'));
    expect(task.route, '/bots/scout/tasks/j1');

    expect((await sourceOf(null)).place, InboxPlace.bot);
  });
}
