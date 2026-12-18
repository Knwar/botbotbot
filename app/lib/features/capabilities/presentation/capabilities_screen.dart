import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../integrations/application/integrations_providers.dart';
import '../../integrations/presentation/capability_sheets.dart';
import '../../integrations/presentation/integrations_widgets.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/capabilities_providers.dart';
import 'hub_sheet.dart';

enum _Tab { skills, plugins, mcp }

/// Skills, plugins and MCP servers (design: Capabilities), for every bot or
/// one ([botId] preselects it): turn each on or off, search the skills and
/// install more from the hub, browse and update plugins, add MCP servers,
/// sign in to them and choose their tools. Plugins and MCP servers take a
/// gateway restart, offered once one changed. [tab] opens 'plugins' or
/// 'mcp' instead of the skills.
class CapabilitiesScreen extends ConsumerStatefulWidget {
  const CapabilitiesScreen({super.key, this.botId, this.tab});

  final String? botId;
  final String? tab;

  @override
  ConsumerState<CapabilitiesScreen> createState() => _CapabilitiesScreenState();
}

class _CapabilitiesScreenState extends ConsumerState<CapabilitiesScreen> {
  late String? _bot = widget.botId;
  late _Tab _tab = switch (widget.tab) {
    'plugins' => _Tab.plugins,
    'mcp' => _Tab.mcp,
    _ => _Tab.skills,
  };
  String _search = '';
  bool _updatingAll = false;
  final _busy = <String>{};

  api.ApiClient get _client => ref.read(apiClientProvider);

  /// Runs a toggle; [key] keeps its switch disabled meanwhile.
  Future<void> _toggle(String key, Future<void> Function() call) async {
    setState(() => _busy.add(key));
    try {
      await call();
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  api.CapabilityToggle _body(bool on) =>
      api.CapabilityToggle(enabled: on, bots: _bot == null ? null : [_bot!]);

  Future<void> _setSkill(api.Skill s, bool on) =>
      _toggle('skill:${s.name}', () async {
        await manage(() => _client.setSkill(name: s.name, body: _body(on)));
        ref.invalidate(skillsProvider);
        await ref.read(skillsProvider.future);
      });

  Future<void> _setPlugin(api.Plugin pl, bool on) =>
      _toggle('plugin:${pl.name}', () async {
        final r = await manage(
          () => _client.setPlugin(name: pl.name, body: _body(on)),
        );
        if (r.restartRequired) {
          ref.read(integrationsRestartProvider.notifier).mark();
        }
        ref.invalidate(pluginsProvider);
        await ref.read(pluginsProvider.future);
      });

  Future<void> _setMcp(api.McpServer s, bool on) =>
      _toggle('mcp:${s.name}', () async {
        final r = await manage(
          () => _client.setMcpServer(name: s.name, body: _body(on)),
        );
        if (r.restartRequired) {
          ref.read(integrationsRestartProvider.notifier).mark();
        }
        ref.invalidate(mcpServersProvider);
        await ref.read(mcpServersProvider.future);
      });

  Future<void> _testMcp(api.McpServer s) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy.add('test:${s.name}'));
    try {
      final r = await manage(
        () => _client.testMcpServer(name: s.name, bot: _bot),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            r.ok
                ? l10n.controlMcpTestOk(r.tools.length)
                : l10n.controlMcpTestFailed,
          ),
          content: SingleChildScrollView(
            child: Text(
              r.ok
                  ? r.tools.join('\n')
                  : r.error ?? l10n.controlMcpTestNoDetail,
              style: DsTheme.mono(context, size: 13),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.controlDone),
            ),
          ],
        ),
      );
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove('test:${s.name}'));
    }
  }

  Future<void> _updateAll() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _updatingAll = true);
    try {
      final r = await manage(_client.updateAllPlugins);
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(pluginsProvider);
      if (!mounted) return;
      final updated = r.results
          .where((x) => x.status == api.PluginsUpdatedResultsItemStatus.updated)
          .length;
      final review = [
        for (final x in r.results)
          if (x.status != api.PluginsUpdatedResultsItemStatus.updated &&
              x.status != api.PluginsUpdatedResultsItemStatus.current)
            x.name,
      ];
      showControlDone(
        context,
        [
          l10n.integPluginsUpdated(updated),
          if (review.isNotEmpty) l10n.integPluginsNotUpdated(review.join(', ')),
        ].join(' '),
      );
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _updatingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider).value ?? const <api.Bot>[];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.controlCapTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: DsSegmented<_Tab>(
              segments: [
                DsSegment(_Tab.skills, l10n.controlCapSkills),
                DsSegment(_Tab.plugins, l10n.controlCapPlugins),
                DsSegment(_Tab.mcp, l10n.controlCapMcp),
              ],
              selected: _tab,
              onChanged: (t) => setState(() => _tab = t),
            ),
          ),
          BotSelector(
            bots: bots,
            selected: _bot,
            onChanged: (b) => setState(() => _bot = b),
          ),
          const IntegrationsRestartCard(),
          Expanded(
            child: switch (_tab) {
              _Tab.skills => _skills(context, bots),
              _Tab.plugins => _plugins(context, bots),
              _Tab.mcp => _mcp(context, bots),
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: switch (_tab) {
            _Tab.skills => OutlinedButton(
              onPressed: () async {
                await showHubSheet(context, botId: _bot);
                ref.invalidate(skillsProvider);
              },
              child: Text(l10n.controlHubBrowse),
            ),
            _Tab.plugins => Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('plugins-browse'),
                    onPressed: () async {
                      await context.push(Routes.pluginCatalog());
                      ref.invalidate(pluginsProvider);
                    },
                    child: Text(l10n.integPluginBrowse),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('plugins-update-all'),
                    onPressed: _updatingAll ? null : _updateAll,
                    child: Text(
                      _updatingAll
                          ? l10n.integPluginsUpdating
                          : l10n.integPluginsUpdateAll,
                    ),
                  ),
                ),
              ],
            ),
            _Tab.mcp => OutlinedButton(
              key: const ValueKey('mcp-add-server'),
              onPressed: () async {
                await context.push(Routes.addMcpServer(botId: _bot));
                ref.invalidate(mcpServersProvider);
              },
              child: Text(l10n.integMcpAdd),
            ),
          },
        ),
      ),
    );
  }

  /// The line under a capability: its description, or for all bots, which
  /// bots have it when only some do.
  String _line(
    AppLocalizations l10n,
    String? description,
    List<String> enabledFor,
    List<api.Bot> bots,
  ) {
    final ids = [for (final b in bots) b.id];
    final some =
        _bot == null &&
        enabledFor.isNotEmpty &&
        !capabilityOn(enabledFor, null, ids);
    if (some) {
      final names = [
        for (final id in enabledFor)
          bots.where((b) => b.id == id).firstOrNull?.displayName ?? id,
      ];
      return l10n.controlCapOnFor(names.join(', '));
    }
    return description ?? '';
  }

  Widget _list<T>(
    AsyncValue<List<T>> value, {
    required VoidCallback onRetry,
    required String empty,
    required Widget Function(T item, bool last) row,
    bool Function(T item)? where,
  }) {
    final l10n = AppLocalizations.of(context);
    return switch (value) {
      AsyncError(:final error) when !value.hasValue => ErrorStateView(
        error: error,
        onRetry: onRetry,
      ),
      AsyncData(value: final all) || AsyncLoading(value: final all?) => () {
        final items = [
          for (final i in all)
            if (where == null || where(i)) i,
        ];
        if (items.isEmpty) {
          return DsStateView(icon: Icons.extension_outlined, title: empty);
        }
        return RefreshIndicator(
          onRefresh: () async => onRetry(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, DsSpacing.l),
            children: [
              for (final (i, item) in items.indexed)
                row(item, i == items.length - 1),
            ],
          ),
        );
      }(),
      _ => DsStateView.loading(title: l10n.stateLoading),
    };
  }

  Widget _skills(BuildContext context, List<api.Bot> bots) {
    final l10n = AppLocalizations.of(context);
    final ids = [for (final b in bots) b.id];
    final q = _search.toLowerCase();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: TextField(
            decoration: InputDecoration(
              hintText: l10n.controlCapSearch,
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DsRadius.field),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (s) => setState(() => _search = s.trim()),
          ),
        ),
        Expanded(
          child: _list<api.Skill>(
            ref.watch(skillsProvider),
            onRetry: () => ref.invalidate(skillsProvider),
            empty: q.isEmpty ? l10n.controlCapNoSkills : l10n.controlCapNoMatch,
            where: (s) =>
                q.isEmpty ||
                s.name.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q),
            row: (s, last) => ControlRow(
              key: ValueKey('skill-${s.name}'),
              title: s.name,
              monoTitle: true,
              subtitle: _line(l10n, s.description, s.enabledFor, bots),
              divider: !last,
              trailing: DsSwitch(
                value: capabilityOn(s.enabledFor, _bot, ids),
                label: s.name,
                onChanged: _busy.contains('skill:${s.name}')
                    ? null
                    : (on) => _setSkill(s, on),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _plugins(BuildContext context, List<api.Bot> bots) {
    final l10n = AppLocalizations.of(context);
    final ids = [for (final b in bots) b.id];
    return _list<api.Plugin>(
      ref.watch(pluginsProvider),
      onRetry: () => ref.invalidate(pluginsProvider),
      empty: l10n.controlCapNoPlugins,
      row: (pl, last) => ControlRow(
        key: ValueKey('plugin-${pl.name}'),
        title: pl.name,
        monoTitle: true,
        subtitle: [
          _line(l10n, pl.description, pl.enabledFor, bots),
          if (pl.needsAuth) l10n.controlCapNeedsAuth,
        ].where((s) => s.isNotEmpty).join(' · '),
        divider: !last,
        onTap: () => showPluginSheet(context, plugin: pl),
        trailing: DsSwitch(
          value: capabilityOn(pl.enabledFor, _bot, ids),
          label: pl.name,
          onChanged: _busy.contains('plugin:${pl.name}')
              ? null
              : (on) => _setPlugin(pl, on),
        ),
      ),
    );
  }

  Widget _mcp(BuildContext context, List<api.Bot> bots) {
    final l10n = AppLocalizations.of(context);
    final ids = [for (final b in bots) b.id];
    return _list<api.McpServer>(
      ref.watch(mcpServersProvider),
      onRetry: () => ref.invalidate(mcpServersProvider),
      empty: l10n.controlCapNoMcp,
      row: (s, last) {
        final detail = [
          ?s.transport,
          if (s.tools != null) l10n.controlCapTools(s.tools!),
          if (s.auth == api.McpServerAuth.oauth) l10n.integMcpAuthOauthShort,
        ].join(' · ');
        final line = _line(l10n, s.description, s.enabledFor, bots);
        return ControlRow(
          key: ValueKey('mcp-${s.name}'),
          title: s.name,
          monoTitle: true,
          subtitle: [line, detail].where((x) => x.isNotEmpty).join('\n'),
          divider: !last,
          onTap: () => showMcpServerSheet(context, server: s, botId: _bot),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ControlPillButton(
                label: l10n.controlMcpTest,
                onPressed: _busy.contains('test:${s.name}')
                    ? null
                    : () => _testMcp(s),
              ),
              DsSwitch(
                value: capabilityOn(s.enabledFor, _bot, ids),
                label: s.name,
                onChanged: _busy.contains('mcp:${s.name}')
                    ? null
                    : (on) => _setMcp(s, on),
              ),
            ],
          ),
        );
      },
    );
  }
}
