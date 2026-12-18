import 'package:botbotbot/data/db/app_database.dart';
import 'package:botbotbot/data/repositories/settings_repository.dart';
import 'package:botbotbot/data/repositories/servers_repository.dart';
import 'package:botbotbot/data/sync/machine_data.dart';

import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ServersRepository servers;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    servers = ServersRepository(db);
    settings = SettingsRepository(db);
  });
  tearDown(() => db.close());

  Future<void> storeMain(String serverId) async {
    await servers.upsertBot(Bot(id: 'default', serverId: serverId, name: 'H'));
    await servers.upsertSession(
      const Session(
        id: 'a-chat',
        botId: 'default',
        isMain: true,
        pinned: false,
        archived: false,
      ),
    );
  }

  test('the first machine keeps what is stored', () async {
    await storeMain('https://a');
    await adoptMachine(db, 'https://a');
    expect((await servers.mainSession('default'))?.id, 'a-chat');
    await adoptMachine(db, 'https://a');
    expect((await servers.mainSession('default'))?.id, 'a-chat');
  });

  test('another machine never sees the first one\'s chats', () async {
    await adoptMachine(db, 'https://a');
    await storeMain('https://a');
    await settings.write('theme', 'dark');
    await settings.setMessagesAfter('https://b', 40);
    await settings.setLastSeq('https://b', 7);

    await adoptMachine(db, 'https://b');

    expect(await servers.mainSession('default'), isNull);
    expect(await servers.bots('https://a'), isEmpty);
    // Its cursors start over, so its messages load again; settings stay.
    expect(await settings.messagesAfter('https://b'), 0);
    expect(await settings.lastSeq('https://b'), isNull);
    expect(await settings.read('theme'), 'dark');
    expect(await settings.read(dataMachineKey), 'https://b');
  });
  test('the gate clears only after the previous machine stops', () async {
    await adoptMachine(db, 'https://a');
    final gate = MachineDataGate(db);
    final stopped = Completer<void>();
    gate.stopping(stopped.future);
    final adopted = gate.adopt('https://b');

    // Machine A is still finishing a write.
    await storeMain('https://a');
    await Future<void>.delayed(Duration.zero);
    expect(await settings.read(dataMachineKey), 'https://a');

    stopped.complete();
    await adopted;
    expect(await servers.mainSession('default'), isNull);
    expect(await settings.read(dataMachineKey), 'https://b');
  });
}
