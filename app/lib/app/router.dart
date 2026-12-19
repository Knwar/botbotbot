import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/auth/device_session.dart';
import '../features/activity/presentation/activity_screen.dart';
import '../features/bots/presentation/bot_profile_screen.dart';
import '../features/bots/presentation/new_bot_screen.dart';
import '../features/capabilities/presentation/capabilities_screen.dart';
import '../features/chat/presentation/archived_chats_screen.dart';
import '../features/chat/presentation/bot_chat_screen.dart';
import '../features/chat/presentation/other_chats_screen.dart';
import '../features/chat/presentation/search_chats_screen.dart';
import '../features/chat/presentation/threads_screen.dart';
import '../features/chats/presentation/chats_screen.dart';
import '../features/config/presentation/config_screen.dart';
import '../features/hermes/presentation/hermes_feature_gate.dart';
import '../features/hermes/presentation/your_hermes_screen.dart';
import '../features/inbox/presentation/inbox_screen.dart';
import '../features/integrations/presentation/add_mcp_server_screen.dart';
import '../features/integrations/presentation/integrations_screen.dart';
import '../features/integrations/presentation/memory_provider_screen.dart';
import '../features/integrations/presentation/memory_providers_screen.dart';
import '../features/integrations/presentation/model_routing_screen.dart';
import '../features/integrations/presentation/plugin_catalog_screen.dart';
import '../features/integrations/presentation/tools_screen.dart';
import '../features/integrations/presentation/toolset_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/machine/presentation/logs_screen.dart';
import '../features/machine/presentation/machine_screen.dart';
import '../features/models/presentation/model_server_screen.dart';
import '../features/models/presentation/models_screen.dart';
import '../features/pairing/presentation/pairing_screen.dart';
import '../features/rooms/presentation/new_room_screen.dart';
import '../features/rooms/presentation/room_screen.dart';
import '../features/settings/presentation/devices_screen.dart';
import '../features/settings/presentation/push_setup_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/tasks/presentation/new_task_screen.dart';
import '../features/tasks/presentation/task_thread_screen.dart';
import '../features/usage/presentation/usage_screen.dart';
import '../features/webhooks/presentation/webhooks_screen.dart';
import 'not_found_screen.dart';
import 'shell.dart';

part 'router.g.dart';

/// Route paths. Notification deep links: `/chat` (a message from the main
/// bot), `/bots/{id}/inbox/{itemId}` (an approval), `/bots/{id}/tasks/{taskId}`
/// (a task's news).
abstract final class Routes {
  // The three tabs.
  static const home = '/';
  static const activity = '/activity';
  static const settings = '/settings';

  /// Connect: add a Hermes machine and sign in there.
  static const pair = '/pair';

  /// Add a Hermes machine, starting on the sign-in for [address] (a machine
  /// whose sign-in ended).
  static String signInAgain(String address) =>
      Uri(path: pair, queryParameters: {'address': address}).toString();

  /// The main bot's Bot Chat. A message notification opens it.
  static const chat = '/chat';

  /// The old Routines screen: tasks replaced it, so it opens Activity.
  static const routines = '/routines';

  static const newBot = '/bots/new';

  /// A bot's Bot Chat, or one of its side chats.
  /// A bot's chat: its Bot Chat, or the side chat [sessionId], scrolled to
  /// [messageId] (a search result) when given, with [draft] in the composer.
  static String bot(
    String botId, {
    String? sessionId,
    String? messageId,
    String? draft,
  }) {
    final query = {
      'session': ?sessionId,
      'message': ?messageId,
      'draft': ?draft,
    };
    return Uri(
      path: '/bots/${Uri.encodeComponent(botId)}',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static String threads(String botId) =>
      '/bots/${Uri.encodeComponent(botId)}/threads';
  static String archivedChats(String botId) =>
      '/bots/${Uri.encodeComponent(botId)}/threads/archived';
  static String searchChats(String botId) =>
      '/bots/${Uri.encodeComponent(botId)}/threads/search';

  /// A bot's conversations from other places (Telegram, the CLI, ...).
  static String otherChats(String botId) =>
      '/bots/${Uri.encodeComponent(botId)}/threads/other';

  /// One of them, read-only; [source] and [title] as the list had them.
  static String otherChat(
    String botId,
    String sessionId, {
    required String source,
    String? title,
  }) => Uri(
    path: '${otherChats(botId)}/${Uri.encodeComponent(sessionId)}',
    queryParameters: {'source': source, 'title': ?title},
  ).toString();
  static String botProfile(String botId) =>
      '/bots/${Uri.encodeComponent(botId)}/profile';

  /// A new task for [botId], optionally from a chat message ([prompt]).
  static String newTask(String botId, {String? prompt}) => Uri(
    path: '/bots/${Uri.encodeComponent(botId)}/tasks/new',
    queryParameters: prompt == null ? null : {'prompt': prompt},
  ).toString();
  static String task(String botId, String taskId) =>
      '/bots/${Uri.encodeComponent(botId)}/tasks/${Uri.encodeComponent(taskId)}';
  static String editTask(String botId, String taskId) =>
      '${task(botId, taskId)}/edit';

  static const newRoom = '/rooms/new';
  static String room(String roomId) => '/rooms/${Uri.encodeComponent(roomId)}';

  static const machine = '/settings/machine';

  /// A Hermes log of the machine.
  static const logs = '/settings/logs';
  static const models = '/settings/models';

  /// Models, scrolled to the API keys.
  static const modelsKeys = '/settings/models?section=keys';

  /// A new local model server, and an existing one.
  static const newModelServer = '/settings/models/servers/new';
  static String modelServer(String id) =>
      '/settings/models/servers/${Uri.encodeComponent(id)}';
  static String capabilities({String? botId, String? tab}) => Uri(
    path: '/settings/capabilities',
    queryParameters: {'bot': ?botId, 'tab': ?tab}.isEmpty
        ? null
        : {'bot': ?botId, 'tab': ?tab},
  ).toString();

  /// Integrations: MCP servers, plugins, tool and memory providers, model
  /// fallbacks and routing, for every bot or one.
  static String integrations({String? botId}) =>
      _withBot('/settings/integrations', botId);
  static String tools({String? botId}) =>
      _withBot('/settings/integrations/tools', botId);
  static String tool(String botId, String toolset) => _withBot(
    '/settings/integrations/tools/${Uri.encodeComponent(toolset)}',
    botId,
  );
  static String memoryProviders({String? botId}) =>
      _withBot('/settings/integrations/memory', botId);
  static String memoryProvider(String botId, String name) => _withBot(
    '/settings/integrations/memory/${Uri.encodeComponent(name)}',
    botId,
  );
  static String modelRouting({String? botId}) =>
      _withBot('/settings/integrations/routing', botId);
  static String addMcpServer({String? botId}) =>
      _withBot('/settings/integrations/mcp/new', botId);
  static String pluginCatalog({String? category}) => Uri(
    path: '/settings/integrations/plugins',
    queryParameters: category == null ? null : {'category': category},
  ).toString();
  static String _withBot(String path, String? botId) => Uri(
    path: path,
    queryParameters: botId == null ? null : {'bot': botId},
  ).toString();
  static const config = '/settings/config';

  /// The files and images the bots made or received, for one bot or all.
  static String library({String? botId}) => _withBot('/library', botId);

  /// Usage and cost, for one bot or all.
  static String usage({String? botId}) => _withBot('/usage', botId);

  /// Webhooks; [botId] is the bot whose profile led here.
  static String webhooks({String? botId}) =>
      _withBot('/settings/webhooks', botId);

  /// Your Hermes: the Hermes machine this phone uses, its requirements and sign-in.
  static const yourHermes = '/settings/hermes';

  /// A notification's deep link (spec §8).
  static String inboxItem(String botId, String itemId) =>
      '/bots/${Uri.encodeComponent(botId)}/inbox/${Uri.encodeComponent(itemId)}';
  static const devices = '/settings/devices';
  static const pushSetup = '/settings/push';

  /// Push setup as the last step of pairing: leaving it goes home.
  static const pushSetupOnboarding = '/settings/push?onboarding=1';
}

/// Where an unpaired phone goes: pairing, from anywhere else. Null keeps the
/// location (paired, or not known yet).
String? pairingRedirect(PairingState state, String location) =>
    state == PairingState.unpaired && location != Routes.pair
    ? Routes.pair
    : null;

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final session = ref.watch(deviceSessionProvider);
  final router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: session,
    redirect: (context, state) =>
        pairingRedirect(session.state, state.matchedLocation),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const ChatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.activity,
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.pair,
        builder: (context, state) =>
            PairingScreen(address: state.uri.queryParameters['address']),
      ),
      GoRoute(
        path: Routes.chat,
        builder: (context, state) =>
            MainBotChatScreen(draft: state.uri.queryParameters['draft']),
      ),
      GoRoute(
        path: Routes.routines,
        redirect: (context, state) => Routes.activity,
      ),
      GoRoute(
        path: Routes.newBot,
        builder: (context, state) => const NewBotScreen(),
      ),
      GoRoute(
        path: '/bots/:botId',
        builder: (context, state) => BotChatScreen(
          botId: state.pathParameters['botId']!,
          sessionId: state.uri.queryParameters['session'],
          messageId: state.uri.queryParameters['message'],
          draft: state.uri.queryParameters['draft'],
        ),
        routes: [
          GoRoute(
            path: 'threads',
            builder: (context, state) =>
                ThreadsScreen(botId: state.pathParameters['botId']!),
            routes: [
              GoRoute(
                path: 'archived',
                builder: (context, state) =>
                    ArchivedChatsScreen(botId: state.pathParameters['botId']!),
              ),
              GoRoute(
                path: 'search',
                builder: (context, state) =>
                    SearchChatsScreen(botId: state.pathParameters['botId']!),
              ),
              GoRoute(
                path: 'other',
                builder: (context, state) =>
                    OtherChatsScreen(botId: state.pathParameters['botId']!),
                routes: [
                  GoRoute(
                    path: ':sessionId',
                    builder: (context, state) => OtherChatScreen(
                      botId: state.pathParameters['botId']!,
                      sessionId: state.pathParameters['sessionId']!,
                      source: state.uri.queryParameters['source'] ?? '',
                      title: state.uri.queryParameters['title'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: 'profile',
            builder: (context, state) =>
                BotProfileScreen(botId: state.pathParameters['botId']!),
          ),
          GoRoute(
            path: 'tasks/new',
            builder: (context, state) => NewTaskScreen(
              botId: state.pathParameters['botId']!,
              prompt: state.uri.queryParameters['prompt'],
            ),
          ),
          GoRoute(
            path: 'tasks/:taskId',
            builder: (context, state) => TaskThreadScreen(
              botId: state.pathParameters['botId']!,
              taskId: state.pathParameters['taskId']!,
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => NewTaskScreen(
                  botId: state.pathParameters['botId']!,
                  taskId: state.pathParameters['taskId'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'inbox/:itemId',
            builder: (context, state) =>
                InboxItemScreen(itemId: state.pathParameters['itemId']!),
          ),
        ],
      ),
      GoRoute(
        path: Routes.newRoom,
        builder: (context, state) => const NewRoomScreen(),
      ),
      GoRoute(
        path: '/rooms/:roomId',
        builder: (context, state) =>
            RoomScreen(roomId: state.pathParameters['roomId']!),
      ),
      GoRoute(
        path: Routes.machine,
        builder: (context, state) => const MachineScreen(),
      ),
      GoRoute(
        path: Routes.logs,
        builder: (context, state) => const LogsScreen(),
      ),
      GoRoute(
        path: Routes.models,
        builder: (context, state) => ModelsScreen(
          showKeys: state.uri.queryParameters['section'] == 'keys',
        ),
      ),
      GoRoute(
        path: Routes.newModelServer,
        builder: (context, state) => const ModelServerScreen(),
      ),
      GoRoute(
        path: '/settings/models/servers/:id',
        builder: (context, state) =>
            ModelServerScreen(endpointId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/settings/capabilities',
        builder: (context, state) => CapabilitiesScreen(
          botId: state.uri.queryParameters['bot'],
          tab: state.uri.queryParameters['tab'],
        ),
      ),
      GoRoute(
        path: '/settings/integrations',
        builder: (context, state) => HermesFeatureGate(
          feature: 'integrations',
          child: IntegrationsScreen(botId: state.uri.queryParameters['bot']),
        ),
        routes: [
          GoRoute(
            path: 'tools',
            builder: (context, state) => HermesFeatureGate(
              feature: 'integrations',
              child: ToolsScreen(botId: state.uri.queryParameters['bot']),
            ),
            routes: [
              GoRoute(
                path: ':toolset',
                builder: (context, state) => HermesFeatureGate(
                  feature: 'integrations',
                  child: ToolsetScreen(
                    botId: state.uri.queryParameters['bot'] ?? 'default',
                    toolset: state.pathParameters['toolset']!,
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'memory',
            builder: (context, state) => HermesFeatureGate(
              feature: 'integrations',
              child: MemoryProvidersScreen(
                botId: state.uri.queryParameters['bot'],
              ),
            ),
            routes: [
              GoRoute(
                path: ':name',
                builder: (context, state) => HermesFeatureGate(
                  feature: 'integrations',
                  child: MemoryProviderScreen(
                    botId: state.uri.queryParameters['bot'] ?? 'default',
                    name: state.pathParameters['name']!,
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'routing',
            builder: (context, state) => HermesFeatureGate(
              feature: 'integrations',
              child: ModelRoutingScreen(
                botId: state.uri.queryParameters['bot'],
              ),
            ),
          ),
          GoRoute(
            path: 'mcp/new',
            builder: (context, state) => HermesFeatureGate(
              feature: 'integrations',
              child: AddMcpServerScreen(
                botId: state.uri.queryParameters['bot'],
              ),
            ),
          ),
          GoRoute(
            path: 'plugins',
            builder: (context, state) => HermesFeatureGate(
              feature: 'integrations',
              child: PluginCatalogScreen(
                category: state.uri.queryParameters['category'],
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.config,
        builder: (context, state) => const ConfigScreen(),
      ),
      GoRoute(
        path: '/library',
        builder: (context, state) => HermesFeatureGate(
          feature: 'library',
          child: LibraryScreen(botId: state.uri.queryParameters['bot']),
        ),
      ),
      GoRoute(
        path: '/usage',
        builder: (context, state) => HermesFeatureGate(
          feature: 'usage',
          child: UsageScreen(botId: state.uri.queryParameters['bot']),
        ),
      ),
      GoRoute(
        path: '/settings/webhooks',
        builder: (context, state) => HermesFeatureGate(
          feature: 'webhooks',
          child: WebhooksScreen(botId: state.uri.queryParameters['bot']),
        ),
      ),
      GoRoute(
        path: Routes.yourHermes,
        builder: (context, state) => const YourHermesScreen(),
      ),
      GoRoute(
        path: Routes.devices,
        builder: (context, state) => const DevicesScreen(),
      ),
      GoRoute(
        path: Routes.pushSetup,
        builder: (context, state) => PushSetupScreen(
          onboarding: state.uri.queryParameters['onboarding'] == '1',
        ),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
  ref.onDispose(router.dispose);
  return router;
}
