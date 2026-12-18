import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/providers.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../chat/application/chat_providers.dart';

/// Every bot on the machine, hidden ones too (`GET /bots?includeHidden=true`),
/// the main bot first.
final allBotsProvider = FutureProvider<List<api.Bot>>(
  (ref) => manage(
    () => ref
        .watch(apiClientProvider)
        .listBots(includeHidden: api.ListBotsIncludeHidden.true2),
  ),
);

/// The bots shown in Chats and pickers: all but the hidden ones. Refresh
/// with `ref.invalidate(allBotsProvider)`.
final botsProvider = FutureProvider<List<api.Bot>>(
  (ref) async => [
    for (final b in await ref.watch(allBotsProvider.future))
      if (!b.hidden) b,
  ],
);

/// The bots hidden from Chats (`hidden: true`), to show again.
final hiddenBotsProvider = FutureProvider<List<api.Bot>>(
  (ref) async => [
    for (final b in await ref.watch(allBotsProvider.future))
      if (b.hidden) b,
  ],
);

/// One bot, hidden or not; null data when the machine has no such bot.
final botProvider = Provider.family<AsyncValue<api.Bot?>, String>(
  (ref, botId) => ref
      .watch(allBotsProvider)
      .whenData((bots) => bots.where((b) => b.id == botId).firstOrNull),
);

/// The machine: gateway, scheduler, health (`GET /machine`).
final machineProvider = FutureProvider<api.Machine>(
  (ref) => manage(() => ref.watch(apiClientProvider).getMachine()),
);

/// What runs now, next and lately, across bots (`GET /activity`).
final activityProvider = FutureProvider<api.Activity>(
  (ref) => manage(() => ref.watch(apiClientProvider).getActivity()),
);

/// A bot's tasks (`GET /tasks?bot=`); all bots' with `null`.
final tasksProvider = FutureProvider.family<List<api.Task>, String?>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).listTasks(bot: botId)),
);

/// The rooms (multi-bot discussions).
final roomsProvider = FutureProvider<List<api.Room>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listRooms()),
);

/// The bot's Bot Chat: its always-on conversation (`POST /bots/{id}/bot-chat`
/// finds or makes it), stored like the main thread so [ChatTarget] works
/// for every bot. A side chat is a [ChatTarget] with another session.
final botChatTargetProvider = FutureProvider.family<ChatTarget, String>((
  ref,
  botId,
) async {
  final engine = ref.watch(syncEngineProvider);
  final serverId = ref.watch(serverUrlProvider).value!;
  final client = ref.watch(apiClientProvider);
  final bots = await ref.watch(botsProvider.future);
  final b = bots.where((x) => x.id == botId).firstOrNull;
  final name = b?.displayName ?? botId;
  await engine.servers.upsertBot(
    Bot(id: botId, serverId: serverId, name: name, color: b?.color),
  );
  await engine.ready;
  var session = await engine.servers.mainSession(botId);
  if (session == null) {
    final ref0 = await manage(() => client.openBotChat(id: botId));
    session = Session(
      id: ref0.sessionId,
      botId: botId,
      title: null,
      isMain: true,
      pinned: false,
      archived: false,
    );
    await engine.servers.upsertSession(session);
  }
  return ChatTarget(
    serverId: serverId,
    botId: botId,
    botName: name,
    sessionId: session.id,
  );
});
