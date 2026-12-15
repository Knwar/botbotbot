import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The bot screen. Until the app is paired it shows the empty state; the
/// bot list, chat and runs arrive with their feature cards.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            key: const ValueKey('home-inbox'),
            icon: const Icon(Icons.inbox_outlined),
            tooltip: l10n.inboxTitle,
            onPressed: () => context.push(Routes.inbox),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTitle,
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: DsStateView(
        icon: Icons.smart_toy_outlined,
        title: l10n.homeEmptyTitle,
        message: l10n.homeEmptyMessage,
        actionLabel: l10n.homePairButton,
        onAction: () => context.push(Routes.pair),
      ),
    );
  }
}
