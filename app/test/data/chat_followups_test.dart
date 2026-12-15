import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/repositories/inbox_repository.dart';
import 'package:botbotbot/data/sync/outbox.dart';
import 'package:botbotbot/features/chat/domain/thread.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

InboxItem item({String? runId, String? sessionId, String? promptId}) =>
    InboxItem(
      id: 'i1',
      botId: 'default',
      runId: runId,
      sessionId: sessionId,
      promptId: promptId,
      kind: 'approval',
      summary: 'rm -rf build/',
      payload: '{}',
      risk: 'low',
      status: 'pending',
      answerable: true,
      notifiedLocally: false,
    );

void main() {
  group('belongsToThread', () {
    test('a turn row with the item\'s run matches, session or not', () {
      expect(
        belongsToThread(item(runId: 'r1', sessionId: 'other'), 's1', {'r1'}),
        isTrue,
      );
    });

    test('without a turn row the stored sessionId is the fallback', () {
      expect(
        belongsToThread(item(runId: 'r9', sessionId: 's1'), 's1', {}),
        isTrue,
      );
      expect(
        belongsToThread(item(runId: 'r9', sessionId: 's2'), 's1', {}),
        isFalse,
      );
    });

    test('an item with no stored session falls back to the chat: key', () {
      expect(belongsToThread(item(runId: 'chat:s1:t1'), 's1', {}), isTrue);
      expect(belongsToThread(item(runId: 'chat:s2:t1'), 's1', {}), isFalse);
      expect(belongsToThread(item(), 's1', {}), isFalse);
    });
  });

  group('Run as task input and main session stream', () {
    late AppDatabase db;
    late InboxRepository inbox;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      inbox = InboxRepository(db, OutboxStore(db));
    });
    tearDown(() => db.close());

    Future<void> user(String text, {String? runId}) => db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'm-${text.hashCode}',
            sessionId: 's1',
            role: 'user',
            content: text,
            status: 'sent',
            createdAt: DateTime(2026),
            runId: Value(runId),
          ),
        );

    test('the original message of the turn is used', () async {
      await user('please clean the build folder', runId: 'r1');
      expect(
        await inbox.originalRequest(item(runId: 'r1')),
        'please clean the build folder',
      );
    });

    test('null when the original is not stored', () async {
      expect(await inbox.originalRequest(item(runId: 'r1')), isNull);
      expect(await inbox.originalRequest(item()), isNull);
    });
  });
}
