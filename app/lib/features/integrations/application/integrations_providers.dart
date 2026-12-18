import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// Whether a change made from the Integrations screens waits on a gateway
/// restart (MCP servers, plugins, memory provider, OpenRouter routing). The
/// gateway serves every bot, so one restart applies them all.
class IntegrationsRestart extends Notifier<bool> {
  @override
  bool build() => false;

  void mark() => state = true;

  void clear() => state = false;
}

final integrationsRestartProvider = NotifierProvider<IntegrationsRestart, bool>(
  IntegrationsRestart.new,
);

/// Well-known MCP servers to add in a tap (`GET /mcp-catalog`).
final mcpCatalogProvider =
    FutureProvider.autoDispose<List<api.McpCatalogEntry>>(
      (ref) => manage(() => ref.watch(apiClientProvider).listMcpCatalog()),
    );

/// A search of the plugin catalog: words and a category ('' for every one).
typedef PluginQuery = ({String q, String category});

/// Hermes's plugin catalog, filtered (`GET /plugins/catalog`).
final pluginCatalogProvider = FutureProvider.autoDispose
    .family<api.PluginCatalog, PluginQuery>(
      (ref, query) => manage(
        () => ref
            .watch(apiClientProvider)
            .getPluginCatalog(
              q: query.q.isEmpty ? null : query.q,
              category: query.category.isEmpty ? null : query.category,
              limit: 100,
            ),
      ),
    );

/// A bot's tools with whether each is on (`GET /bots/{id}/tools`).
final botToolsProvider = FutureProvider.autoDispose
    .family<List<api.ToolsetSummary>, String>(
      (ref, botId) =>
          manage(() => ref.watch(apiClientProvider).listBotTools(id: botId)),
    );

/// One tool of a bot: its providers, keys and models.
final botToolProvider = FutureProvider.autoDispose
    .family<api.ToolsetDetail, (String, String)>(
      (ref, key) => manage(
        () => ref
            .watch(apiClientProvider)
            .getBotTool(id: key.$1, toolset: key.$2),
      ),
    );

/// A bot's memory providers and the one in use.
final memoryProvidersProvider = FutureProvider.autoDispose
    .family<api.MemoryProviders, String>(
      (ref, botId) => manage(
        () => ref.watch(apiClientProvider).listMemoryProviders(id: botId),
      ),
    );

/// A memory provider's settings for a bot.
final memoryProviderConfigProvider = FutureProvider.autoDispose
    .family<api.MemoryProviderConfig, (String, String)>(
      (ref, key) => manage(
        () => ref
            .watch(apiClientProvider)
            .getMemoryProvider(id: key.$1, name: key.$2),
      ),
    );

/// A bot's fallback models and OpenRouter routing ('' for the main bot).
final modelRoutingProvider = FutureProvider.autoDispose
    .family<api.ModelRouting, String>(
      (ref, botId) => manage(
        () => ref
            .watch(apiClientProvider)
            .getModelRouting(bot: botId.isEmpty ? null : botId),
      ),
    );

/// The fields of a memory provider's form to show, given what is entered so
/// far: a field with conditions shows only when each one holds.
List<api.MemoryField> visibleMemoryFields(
  List<api.MemoryField> fields,
  Map<String, String> values,
) => [
  for (final f in fields)
    if (f.showWhen.every((c) => (values[c.key] ?? '') == c.value)) f,
];

/// What a memory field holds now: what was typed, else what is saved
/// (never a secret, which the phone does not get back).
String memoryFieldValue(api.MemoryField f, Map<String, String> edits) =>
    edits[f.key] ?? f.value ?? '';

/// The changes to send for a memory provider's form: every edited field
/// that is shown, with a secret left blank kept as it is.
Map<String, String> memoryChanges(
  List<api.MemoryField> fields,
  Map<String, String> edits,
) {
  final shown = visibleMemoryFields(fields, {
    for (final f in fields) f.key: memoryFieldValue(f, edits),
  });
  return {
    for (final f in shown)
      if (edits.containsKey(f.key) &&
          !(f.kind == api.MemoryFieldKind.secret && edits[f.key]!.isEmpty))
        f.key: edits[f.key]!,
  };
}

/// The tools of an MCP server to leave out, given every tool it offers and
/// those chosen; empty when every one is chosen.
List<String> mcpExcluded(List<String> all, Set<String> chosen) => [
  for (final t in all)
    if (!chosen.contains(t)) t,
];

/// Which of [all] a server's filter lets through.
Set<String> mcpAllowed(
  List<String> all, {
  List<String>? include,
  List<String>? exclude,
}) => {
  for (final t in all)
    if ((include == null || include.contains(t)) &&
        !(exclude ?? const []).contains(t))
      t,
};
