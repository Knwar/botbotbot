import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/auth/device_session.dart';
import '../features/bots/presentation/home_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/inbox/presentation/inbox_screen.dart';
import '../features/pairing/presentation/pairing_screen.dart';
import '../features/routines/presentation/routines_screen.dart';
import '../features/runs/presentation/runs_route.dart';
import '../features/settings/presentation/devices_screen.dart';
import '../features/settings/presentation/push_setup_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'not_found_screen.dart';

part 'router.g.dart';

/// Route paths. Deep links from notifications (`/bots/{id}/inbox/{itemId}`)
/// are added with the inbox card.
abstract final class Routes {
  static const home = '/';
  static const pair = '/pair';
  static const settings = '/settings';
  static const inbox = '/inbox';

  /// The chat with the main bot. A message notification opens it.
  static const chat = '/chat';

  /// The chat, with [text] in the composer.
  static String chatDraft(String text) =>
      Uri(path: chat, queryParameters: {'draft': text}).toString();
  static const routines = '/routines';

  /// A notification's deep link (spec §8).
  static String inboxItem(String botId, String itemId) =>
      '/bots/${Uri.encodeComponent(botId)}/inbox/${Uri.encodeComponent(itemId)}';
  static const devices = '/settings/devices';
  static const pushSetup = '/settings/push';

  /// Push setup as the last step of pairing: leaving it goes home.
  static const pushSetupOnboarding = '/settings/push?onboarding=1';
  static String runs(String botId) => '/bots/$botId/runs';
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
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: Routes.chat.substring(1),
            builder: (context, state) =>
                ChatScreen(draft: state.uri.queryParameters['draft']),
          ),
          GoRoute(
            path: Routes.routines.substring(1),
            builder: (context, state) => const RoutinesRoute(),
          ),
          GoRoute(
            path: 'bots/:botId/runs',
            builder: (context, state) =>
                RunsRoute(botId: state.pathParameters['botId']!),
          ),
          GoRoute(
            path: Routes.pair.substring(1),
            builder: (context, state) => const PairingScreen(),
          ),
          GoRoute(
            path: Routes.settings.substring(1),
            builder: (context, state) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'devices',
                builder: (context, state) => const DevicesScreen(),
              ),
              GoRoute(
                path: 'push',
                builder: (context, state) => PushSetupScreen(
                  onboarding: state.uri.queryParameters['onboarding'] == '1',
                ),
              ),
            ],
          ),
          GoRoute(
            path: Routes.inbox.substring(1),
            builder: (context, state) => const InboxScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/bots/:botId/inbox/:itemId',
        builder: (context, state) =>
            InboxItemScreen(itemId: state.pathParameters['itemId']!),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
  ref.onDispose(router.dispose);
  return router;
}
