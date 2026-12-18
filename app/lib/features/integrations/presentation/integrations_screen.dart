import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../capabilities/application/capabilities_providers.dart';
import 'integrations_widgets.dart';

/// Integrations (Settings, and a bot's profile with [botId]): what the bots
/// connect to beyond chat. MCP servers, plugins, skills, the providers
/// behind each tool, the memory provider, and fallback models with
/// OpenRouter routing.
class IntegrationsScreen extends ConsumerWidget {
  const IntegrationsScreen({super.key, this.botId});

  final String? botId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mcp = ref.watch(mcpServersProvider).value;
    final plugins = ref.watch(pluginsProvider).value;
    final skills = ref.watch(skillsProvider).value;
    bool on(List<String> enabledFor) =>
        botId == null ? enabledFor.isNotEmpty : enabledFor.contains(botId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.integTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, DsSpacing.l),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              l10n.integIntro,
              style: TextStyle(
                fontSize: 14,
                color: DsPalette.of(context).textMuted,
              ),
            ),
          ),
          const IntegrationsRestartCard(),
          DsSectionLabel(l10n.integSectionConnect),
          DsNavRow(
            key: const ValueKey('integ-mcp'),
            label: l10n.integMcpServers,
            value: mcp == null
                ? null
                : l10n.integOnCount(mcp.where((s) => on(s.enabledFor)).length),
            onTap: () =>
                context.push(Routes.capabilities(botId: botId, tab: 'mcp')),
          ),
          DsNavRow(
            key: const ValueKey('integ-plugins'),
            label: l10n.integPlugins,
            value: plugins == null
                ? null
                : l10n.integOnCount(
                    plugins.where((p) => on(p.enabledFor)).length,
                  ),
            onTap: () =>
                context.push(Routes.capabilities(botId: botId, tab: 'plugins')),
          ),
          DsNavRow(
            key: const ValueKey('integ-skills'),
            label: l10n.integSkills,
            value: skills == null
                ? null
                : l10n.integOnCount(
                    skills.where((s) => on(s.enabledFor)).length,
                  ),
            divider: false,
            onTap: () => context.push(Routes.capabilities(botId: botId)),
          ),
          DsSectionLabel(l10n.integSectionProviders),
          DsNavRow(
            key: const ValueKey('integ-tools'),
            label: l10n.integTools,
            value: l10n.integToolsValue,
            onTap: () => context.push(Routes.tools(botId: botId)),
          ),
          DsNavRow(
            key: const ValueKey('integ-memory'),
            label: l10n.integMemoryProviders,
            value: l10n.integMemoryProvidersValue,
            onTap: () => context.push(Routes.memoryProviders(botId: botId)),
          ),
          DsNavRow(
            key: const ValueKey('integ-routing'),
            label: l10n.integRouting,
            value: l10n.integRoutingValue,
            divider: false,
            onTap: () => context.push(Routes.modelRouting(botId: botId)),
          ),
        ],
      ),
    );
  }
}
