import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// Skills on the machine with the bots each is on for (`GET /skills`).
final skillsProvider = FutureProvider<List<api.Skill>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listSkills()),
);

/// Plugins on the machine (`GET /plugins`).
final pluginsProvider = FutureProvider<List<api.Plugin>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listPlugins()),
);

/// MCP servers on the machine (`GET /mcp-servers`).
final mcpServersProvider = FutureProvider<List<api.McpServer>>(
  (ref) => manage(() => ref.watch(apiClientProvider).listMcpServers()),
);

/// Skills hub results for a search; featured skills for an empty one.
final hubSearchProvider = FutureProvider.autoDispose
    .family<List<api.HubSkill>, String>(
      (ref, q) => manage(
        () => ref
            .watch(apiClientProvider)
            .searchSkillsHub(q: q.isEmpty ? null : q),
      ),
    );

/// Whether a capability with [enabledFor] is on for [botId], or for every
/// one of [allBots] when [botId] is null.
bool capabilityOn(
  List<String> enabledFor,
  String? botId,
  List<String> allBots,
) {
  if (botId != null) return enabledFor.contains(botId);
  if (allBots.isEmpty) return enabledFor.isNotEmpty;
  return allBots.every(enabledFor.contains);
}
