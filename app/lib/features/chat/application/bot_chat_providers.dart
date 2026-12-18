import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../data/providers.dart';
import '../../../data/remote/providers.dart';
import '../../bots/application/bots_providers.dart';
import 'chat_providers.dart';

/// A bot's Bot Chat (no session) or one of its side chats.
typedef BotThread = ({String botId, String? sessionId});

/// What a bot's chat screen talks to: its Bot Chat, or the side chat
/// `sessionId`. Without Hermes management the main bot still chats, in the
/// thread the app found for it before bots existed ([chatTargetProvider]).
final botThreadTargetProvider = FutureProvider.family<ChatTarget, BotThread>((
  ref,
  thread,
) async {
  final sessionId = thread.sessionId;
  if (sessionId != null) {
    return ChatTarget(
      serverId: ref.watch(serverUrlProvider).value!,
      botId: thread.botId,
      botName:
          ref.watch(botProvider(thread.botId)).value?.displayName ??
          thread.botId,
      sessionId: sessionId,
    );
  }
  try {
    return await ref.watch(botChatTargetProvider(thread.botId).future);
  } on RemoteError catch (e) {
    if (!isManagementNotSetUp(e)) rethrow;
    final main = await ref.watch(chatTargetProvider.future);
    if (main == null || main.botId != thread.botId) rethrow;
    return main;
  }
});

/// The session title Hermes gives a bot's Bot Chat.
const botChatTitle = 'Bot Chat';

/// The follow-up chats of [botId]'s tasks: sessions that are not side
/// chats.
final taskChatIdsProvider = Provider.family<Set<String>, String>((ref, botId) {
  final tasks = ref.watch(tasksProvider(botId)).value ?? const <api.Task>[];
  return {for (final t in tasks) ?t.chatSessionId};
});

/// A bot's side chats: its Hermes sessions other than the Bot Chat and its
/// tasks' follow-up chats, pinned ones first. What Hermes lists is stored
/// on the phone too (for search and the Archived view).
final sideChatsProvider = FutureProvider.family<List<SessionDto>, String>((
  ref,
  botId,
) async {
  final sessions = await ref.watch(gatewayProvider).listSessions(botId);
  String? botChat;
  try {
    botChat = (await ref.watch(botChatTargetProvider(botId).future)).sessionId;
  } on RemoteError {
    botChat = null;
  }
  final taskChats = ref.watch(taskChatIdsProvider(botId));
  final side = [
    for (final s in sessions)
      if (s.id != botChat &&
          s.title != botChatTitle &&
          !taskChats.contains(s.id) &&
          !s.archived)
        s,
  ];
  final engine = ref.read(syncEngineProvider);
  await engine.ready;
  await engine.sideChats.applyList(botId, side);
  return sortSideChats(side);
});

/// Pinned first; otherwise Hermes's order (most recently used first).
List<SessionDto> sortSideChats(List<SessionDto> list) => [
  ...list.where((s) => s.pinned),
  ...list.where((s) => !s.pinned),
];

/// The Archived view of a bot's side chats: Hermes's list when the
/// companion can ask Hermes's dashboard ([localOnly] false), else the chats
/// this phone archived or saw archived.
final archivedChatsProvider =
    FutureProvider.family<({List<SessionDto> chats, bool localOnly}), String>((
      ref,
      botId,
    ) async {
      final engine = ref.read(syncEngineProvider);
      await engine.ready;
      try {
        final list = await ref
            .watch(gatewayProvider)
            .listArchivedSessions(botId);
        final taskChats = ref.watch(taskChatIdsProvider(botId));
        final chats = [
          for (final s in list)
            if (s.title != botChatTitle && !taskChats.contains(s.id)) s,
        ];
        await engine.sideChats.applyList(botId, chats, archived: true);
        return (chats: chats, localOnly: false);
      } on RemoteError catch (e) {
        if (!isManagementNotSetUp(e)) rethrow;
        final local = await engine.sideChats.archived(botId);
        return (
          chats: [
            for (final s in local)
              SessionDto(
                id: s.id,
                title: s.title,
                archived: true,
                lastActive: s.lastActive,
              ),
          ],
          localOnly: true,
        );
      }
    });

/// How many tasks [botId] is running now.
final runningCountProvider = Provider.family<int, String>(
  (ref, botId) =>
      ref
          .watch(activityProvider)
          .value
          ?.running
          .where((r) => r.botId == botId)
          .length ??
      0,
);

/// How many of a bot's other conversations one page lists.
const otherChatsPage = 50;

/// The first page of a bot's conversations from other places (Telegram,
/// Slack, the CLI, scheduled runs, ...), most recently active first. They
/// are not side chats: the app reads them, it does not send into them.
final otherChatsProvider = FutureProvider.family<api.OtherSessions, String>(
  (ref, botId) => manage(
    () => ref
        .watch(apiClientProvider)
        .listOtherSessions(id: botId, limit: otherChatsPage),
  ),
);

/// The last [otherChatRows] messages of one of a bot's other conversations.
final otherChatTranscriptProvider =
    FutureProvider.family<List<TranscriptRow>, BotThread>(
      (ref, thread) => ref
          .watch(gatewayProvider)
          .listSessionTranscript(
            thread.botId,
            thread.sessionId!,
            limit: otherChatRows,
          ),
    );

/// How many messages of another conversation are read.
const otherChatRows = 500;

/// A chat's own model and reasoning effort, and its bot's model
/// (`GET /bots/{id}/sessions/{sid}/settings`).
final chatSettingsProvider = FutureProvider.family<api.ChatSettings, BotThread>(
  (ref, thread) => manage(
    () => ref
        .watch(apiClientProvider)
        .getChatSettings(id: thread.botId, sid: thread.sessionId!),
  ),
);
