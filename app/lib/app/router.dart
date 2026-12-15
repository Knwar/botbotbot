import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/auth/device_session.dart';
import '../features/bots/presentation/home_screen.dart';
import '../features/pairing/presentation/pairing_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'not_found_screen.dart';

part 'router.g.dart';

/// Route paths. Deep links from notifications (`/bots/{id}/inbox/{itemId}`)
/// are added with the inbox card.
abstract final class Routes {
  static const home = '/';
  static const pair = '/pair';
  static const settings = '/settings';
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
            path: Routes.pair.substring(1),
            builder: (context, state) => const PairingScreen(),
          ),
          GoRoute(
            path: Routes.settings.substring(1),
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
  ref.onDispose(router.dispose);
  return router;
}
