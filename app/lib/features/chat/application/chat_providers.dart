import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';
import '../../../data/providers.dart';

/// What the main thread talks to: the first bot of the server and its newest
/// session (spec §8 "chat").
class ChatTarget {
  const ChatTarget({
    required this.serverId,
    required this.botId,
    required this.botName,
    required this.sessionId,
  });

  final String serverId;
  final String botId;
  final String botName;
  final String sessionId;
}

/// Finds (or creates) the main thread. Online it asks the server; offline it
/// uses what is stored, and fails only when nothing is stored yet.
///
/// No bot at all is `null`.
final chatTargetProvider = FutureProvider<ChatTarget?>((ref) async {
  final engine = ref.watch(syncEngineProvider);
  final gateway = ref.watch(gatewayProvider);
  final serverId = ref.watch(serverUrlProvider).value!;

  Bot? bot;
  try {
    final bots = await gateway.listBots();
    if (bots.isEmpty) return null;
    final b = bots.first;
    bot = Bot(id: b.id, serverId: serverId, name: b.name, color: b.color);
    await engine.servers.upsertBot(bot);
  } on RemoteError {
    bot = (await engine.servers.bots(serverId)).firstOrNull;
    if (bot == null) rethrow;
  }

  await engine.ready;
  var session = await engine.servers.mainSession(bot.id);
  if (session == null) {
    // PROVISIONAL: the newest session is the first one Hermes lists.
    final existing = await gateway.listSessions(bot.id);
    final s = existing.firstOrNull ?? await gateway.createSession(bot.id);
    session = Session(
      id: s.id,
      botId: bot.id,
      title: s.title,
      isMain: true,
      pinned: false,
      archived: false,
    );
    await engine.servers.upsertSession(session);
  }
  return ChatTarget(
    serverId: serverId,
    botId: bot.id,
    botName: bot.name,
    sessionId: session.id,
  );
});

/// `chatTransport` from `/capabilities`, as the sync engine stored it
/// (spec §5, §8). Null until the server has answered once.
final chatTransportProvider = StreamProvider<String?>((ref) {
  final serverId = ref.watch(serverUrlProvider).value!;
  return ref
      .watch(syncEngineProvider)
      .servers
      .watchServer(serverId)
      .map((s) => s?.chatTransport);
});

/// The id of [botId]'s main session, once the main thread has been found:
/// what "Run as task" sends as `X-Hermes-Session-Id` (spec §8).
final mainSessionIdProvider = StreamProvider.family<String?, String>(
  (ref, botId) => ref
      .watch(syncEngineProvider)
      .servers
      .watchMainSession(botId)
      .map((s) => s?.id),
);

final messagesProvider = StreamProvider.family<List<Message>, String>(
  (ref, sessionId) =>
      ref.watch(syncEngineProvider).messages.watchSession(sessionId),
);

/// Approvals and clarify requests of a bot, in any status.
final chatRequestsProvider = StreamProvider.family<List<InboxItem>, String>(
  (ref, botId) => ref.watch(syncEngineProvider).inbox.watchRequests(botId),
);

/// The chat turns of a session (their run rows), to place cards by run.
final chatTurnsProvider = StreamProvider.family<List<Run>, String>(
  (ref, sessionId) => ref.watch(syncEngineProvider).chat.watchTurns(sessionId),
);

/// Tool chips of one turn.
final toolStepsProvider = StreamProvider.family<List<RunStep>, String>(
  (ref, runId) => ref.watch(syncEngineProvider).chat.watchSteps(runId),
);

/// Messages queued in a session behind the reply in progress.
final queuedMessagesProvider =
    StreamProvider.family<List<QueuedMessage>, String>(
      (ref, sessionId) => ref.watch(syncEngineProvider).queue.watch(sessionId),
    );

/// Whether a session's queue waits after a Stop.
final queuePausedProvider = StreamProvider.family<bool, String>(
  (ref, sessionId) =>
      ref.watch(syncEngineProvider).queue.watchPaused(sessionId),
);
