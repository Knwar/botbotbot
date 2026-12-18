import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';

/// The three tabs (Chats, Activity, Settings) and the bar under them. Each
/// tab keeps its own stack ([StatefulNavigationShell]); screens that open
/// from a tab (a bot's chat, a task) cover the bar.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: shell,
      bottomNavigationBar: DsTabBar(
        selected: shell.currentIndex,
        onSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        tabs: [
          DsTab(Icons.chat_bubble_outline_rounded, l10n.navChats),
          DsTab(Icons.schedule_rounded, l10n.navActivity),
          DsTab(Icons.tune_rounded, l10n.navSettings),
        ],
      ),
    );
  }
}

class DsTab {
  const DsTab(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// The bar: a hairline on top, the chrome colour, the selected tab in the
/// accent.
class DsTabBar extends StatelessWidget {
  const DsTabBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<DsTab> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(
            children: [
              for (final (i, t) in tabs.indexed)
                Expanded(
                  child: Semantics(
                    selected: i == selected,
                    button: true,
                    child: InkResponse(
                      onTap: () => onSelected(i),
                      radius: 40,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              t.icon,
                              size: 22,
                              color: i == selected ? p.accent : p.textMuted,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: i == selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: i == selected ? p.accent : p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A screen not built yet (development only).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: DsStateView(
      icon: Icons.construction_rounded,
      title: AppLocalizations.of(context).screenComingSoon,
    ),
  );
}
