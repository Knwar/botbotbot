import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/routines_providers.dart';

/// Reloads a bot's routines when [child] is shown ([onOpen]) or left
/// ([onLeave]); the Today screen keeps the list alive, and Hermes adds
/// routines on its own, often from a chat.
class RoutinesRefresh extends ConsumerStatefulWidget {
  const RoutinesRefresh({
    super.key,
    required this.botId,
    required this.child,
    this.onOpen = false,
    this.onLeave = false,
  });

  /// Null while the bot is not known yet: nothing to reload.
  final String? botId;
  final Widget child;
  final bool onOpen;
  final bool onLeave;

  @override
  ConsumerState<RoutinesRefresh> createState() => _RoutinesRefreshState();
}

class _RoutinesRefreshState extends ConsumerState<RoutinesRefresh> {
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    // Kept for dispose, where ref may no longer be used.
    _container = ProviderScope.containerOf(context, listen: false);
    final botId = widget.botId;
    if (widget.onOpen && botId != null) {
      Future.microtask(() => _reload(botId));
    }
  }

  @override
  void dispose() {
    final botId = widget.botId;
    if (widget.onLeave && botId != null) _reload(botId);
    super.dispose();
  }

  /// Invalidating does nothing to a list nobody is showing; one that is
  /// shown reloads, keeping its old rows on screen while it does.
  void _reload(String botId) => _container.invalidate(routinesProvider(botId));

  @override
  Widget build(BuildContext context) => widget.child;
}
