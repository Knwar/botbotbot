import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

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

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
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
