import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../capabilities/application/capabilities_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../application/integrations_providers.dart';
import 'mcp_sign_in.dart';

/// An MCP server's sheet: how it connects, sign in (OAuth), choose which of
/// its tools the bots get, and remove it. [botId] is the bot the screen acts
/// on (null for every bot).
Future<void> showMcpServerSheet(
  BuildContext context, {
  required api.McpServer server,
  String? botId,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _McpServerSheet(server: server, botId: botId),
);

class _McpServerSheet extends ConsumerStatefulWidget {
  const _McpServerSheet({required this.server, this.botId});

  final api.McpServer server;
  final String? botId;

  @override
  ConsumerState<_McpServerSheet> createState() => _McpServerSheetState();
}

class _McpServerSheetState extends ConsumerState<_McpServerSheet> {
  bool _busy = false;

  api.McpServer get _s => widget.server;
  api.ApiClient get _client => ref.read(apiClientProvider);

  /// The bot an action that needs one bot uses: the chosen one when it has
  /// the server, else the first that does.
  String get _bot =>
      widget.botId != null && _s.installedFor.contains(widget.botId)
      ? widget.botId!
      : (_s.installedFor.firstOrNull ?? widget.botId ?? 'default');

  Future<void> _signIn() async {
    final ok = await signInToMcpServer(context, name: _s.name, bot: _bot);
    if (ok && mounted) {
      showControlDone(
        context,
        AppLocalizations.of(context).integSignInDone(_s.name),
      );
    }
  }

  Future<void> _chooseTools() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final test = await manage(
        () => _client.testMcpServer(name: _s.name, bot: _bot),
      );
      if (!mounted) return;
      if (!test.ok) {
        showControlDone(context, test.error ?? l10n.controlMcpTestFailed);
        return;
      }
      // Tools left out may be missing from a live server's list: keep them
      // so they can be chosen again.
      final all = [
        ...test.tools,
        for (final t in _s.toolsExclude ?? const <String>[])
          if (!test.tools.contains(t)) t,
      ];
      setState(() => _busy = false);
      final chosen = await showDialog<Set<String>>(
        context: context,
        builder: (_) => _ToolsDialog(
          name: _s.name,
          tools: all,
          allowed: mcpAllowed(
            all,
            include: _s.toolsInclude,
            exclude: _s.toolsExclude,
          ),
        ),
      );
      if (chosen == null || !mounted) return;
      setState(() => _busy = true);
      final excluded = mcpExcluded(all, chosen);
      final r = await manage(
        () => _client.setMcpServerTools(
          name: _s.name,
          body: api.McpToolFilter(
            exclude: excluded.isEmpty ? null : excluded,
            bots: widget.botId == null ? null : [widget.botId!],
          ),
        ),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(mcpServersProvider);
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.integMcpRemoveTitle(_s.name),
      message: widget.botId == null
          ? l10n.integMcpRemoveAll
          : l10n.integMcpRemoveOne,
      confirmLabel: l10n.integRemove,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => _client.removeMcpServer(name: _s.name, bot: widget.botId),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(mcpServersProvider);
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final fromPlugin = _s.source == api.McpServerSource.plugin;
    final filter = _s.toolsInclude != null
        ? l10n.integMcpToolsOnly(_s.toolsInclude!.join(', '))
        : (_s.toolsExclude?.isNotEmpty ?? false)
        ? l10n.integMcpToolsExcept(_s.toolsExclude!.join(', '))
        : l10n.integMcpToolsAll;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _s.name,
              style: DsTheme.mono(context, size: 18, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            if (_s.url != null || _s.command != null)
              Text(
                _s.url ?? _s.command!,
                style: DsTheme.mono(context, size: 13),
              ),
            const SizedBox(height: 4),
            Text(
              [
                switch (_s.auth) {
                  api.McpServerAuth.oauth => l10n.integMcpAuthOauth,
                  api.McpServerAuth.header => l10n.integMcpAuthToken,
                  _ => l10n.integMcpAuthNone,
                },
                if (fromPlugin) l10n.integMcpFromPlugin(_s.plugin ?? ''),
                filter,
              ].join('\n'),
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
            const SizedBox(height: 16),
            if (_busy) ...[const DsProgressBar(), const SizedBox(height: 12)],
            if (_s.auth == api.McpServerAuth.oauth)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(
                  key: const ValueKey('mcp-sign-in'),
                  onPressed: _busy ? null : _signIn,
                  child: Text(l10n.integSignIn),
                ),
              ),
            if (fromPlugin && _s.auth == api.McpServerAuth.oauth)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l10n.integMcpPluginSignInHint,
                  style: TextStyle(fontSize: 12, color: p.textMuted),
                ),
              ),
            OutlinedButton(
              key: const ValueKey('mcp-tools'),
              onPressed: _busy ? null : _chooseTools,
              child: Text(l10n.integMcpChooseTools),
            ),
            if (!fromPlugin) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('mcp-remove'),
                style: TextButton.styleFrom(foregroundColor: p.danger),
                onPressed: _busy ? null : _remove,
                child: Text(l10n.integRemove),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToolsDialog extends StatefulWidget {
  const _ToolsDialog({
    required this.name,
    required this.tools,
    required this.allowed,
  });

  final String name;
  final List<String> tools;
  final Set<String> allowed;

  @override
  State<_ToolsDialog> createState() => _ToolsDialogState();
}

class _ToolsDialogState extends State<_ToolsDialog> {
  late final _chosen = {...widget.allowed};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.integMcpToolsTitle(widget.name)),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final t in widget.tools)
              CheckboxListTile(
                key: ValueKey('tool-$t'),
                value: _chosen.contains(t),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(t, style: DsTheme.mono(context, size: 13)),
                onChanged: (v) => setState(
                  () => v == true ? _chosen.add(t) : _chosen.remove(t),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.controlCancel),
        ),
        FilledButton(
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.pop(context, _chosen),
          child: Text(l10n.controlSave),
        ),
      ],
    );
  }
}

/// A plugin's sheet: update it from its source, or remove it.
Future<void> showPluginSheet(
  BuildContext context, {
  required api.Plugin plugin,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (_) => _PluginSheet(plugin: plugin),
);

class _PluginSheet extends ConsumerStatefulWidget {
  const _PluginSheet({required this.plugin});

  final api.Plugin plugin;

  @override
  ConsumerState<_PluginSheet> createState() => _PluginSheetState();
}

class _PluginSheetState extends ConsumerState<_PluginSheet> {
  bool _busy = false;

  api.Plugin get _p => widget.plugin;

  Future<void> _update() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => ref.read(apiClientProvider).updatePlugin(name: _p.name),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(pluginsProvider);
      if (!mounted) return;
      showControlDone(context, switch (r.status) {
        api.PluginUpdatedStatus.updated => l10n.integPluginUpdated(_p.name),
        api.PluginUpdatedStatus.current => l10n.integPluginCurrent(_p.name),
        api.PluginUpdatedStatus.needsReview => l10n.integPluginNeedsReview,
        _ => r.error ?? l10n.controlChangeFailed,
      });
      Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.integPluginRemoveTitle(_p.name),
      message: l10n.integPluginRemoveMessage,
      confirmLabel: l10n.integRemove,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => ref.read(apiClientProvider).removePlugin(name: _p.name),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(pluginsProvider);
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _p.name,
              style: DsTheme.mono(context, size: 18, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (_p.description.isNotEmpty) _p.description,
                [?_p.version, ?_p.source].join(' · '),
              ].where((s) => s.isNotEmpty).join('\n'),
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
            const SizedBox(height: 16),
            if (_busy) ...[const DsProgressBar(), const SizedBox(height: 12)],
            if (_p.canUpdate ?? false)
              OutlinedButton(
                key: const ValueKey('plugin-update'),
                onPressed: _busy ? null : _update,
                child: Text(l10n.integPluginUpdate),
              ),
            if (_p.canRemove ?? false) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('plugin-remove'),
                style: TextButton.styleFrom(foregroundColor: p.danger),
                onPressed: _busy ? null : _remove,
                child: Text(l10n.integRemove),
              ),
            ],
            if (!(_p.canUpdate ?? false) && !(_p.canRemove ?? false))
              Text(
                l10n.integPluginBuiltIn,
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}
