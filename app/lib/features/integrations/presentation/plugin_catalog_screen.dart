import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../capabilities/application/capabilities_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/integrations_providers.dart';
import 'integrations_widgets.dart';

/// Hermes's plugin categories, in its catalog's order.
const pluginCategories = [
  'memory',
  'tools',
  'voice',
  'web',
  'models',
  'platform',
  'automation',
  'desktop',
  'general',
];

/// The plugin catalog (Hermes dashboard: Plugins, Browse): search by words
/// and category, and install one, switched on for every bot. An install
/// runs on the machine; the gateway restarts to load it.
class PluginCatalogScreen extends ConsumerStatefulWidget {
  const PluginCatalogScreen({super.key, this.category});

  final String? category;

  @override
  ConsumerState<PluginCatalogScreen> createState() =>
      _PluginCatalogScreenState();
}

class _PluginCatalogScreenState extends ConsumerState<PluginCatalogScreen> {
  late String _category = widget.category ?? '';
  String _q = '';
  String? _installing;

  PluginQuery get _query => (q: _q, category: _category);

  String _categoryLabel(AppLocalizations l10n, String c) => switch (c) {
    'memory' => l10n.integCatMemory,
    'tools' => l10n.integCatTools,
    'voice' => l10n.integCatVoice,
    'web' => l10n.integCatWeb,
    'models' => l10n.integCatModels,
    'platform' => l10n.integCatPlatform,
    'automation' => l10n.integCatAutomation,
    'desktop' => l10n.integCatDesktop,
    'general' => l10n.integCatGeneral,
    _ => c,
  };

  Future<void> _install(api.PluginCatalogEntry e) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _installing = e.name);
    try {
      final r = await manage(
        () => ref
            .read(apiClientProvider)
            .installPlugin(body: api.InstallPluginRequest(catalogName: e.name)),
      );
      if (!mounted) return;
      setState(() => _installing = null);
      if (!r.ok) {
        showControlDone(context, r.error ?? l10n.integInstallFailed);
        return;
      }
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref
        ..invalidate(pluginsProvider)
        ..invalidate(pluginCatalogProvider);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.integPluginInstalled(r.name ?? e.name)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.restartRequired
                    ? l10n.integPluginInstalledRestart
                    : l10n.integPluginInstalledReady,
              ),
              if (r.missingEnv.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(l10n.integPluginNeedsKeys),
                const SizedBox(height: 4),
                Text(
                  r.missingEnv.join('\n'),
                  style: DsTheme.mono(context, size: 13),
                ),
              ],
              for (final w in r.warnings) ...[
                const SizedBox(height: 8),
                Text(w, style: const TextStyle(fontSize: 13)),
              ],
            ],
          ),
          actions: [
            if (r.missingEnv.isNotEmpty)
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  this.context.push(Routes.modelsKeys);
                },
                child: Text(l10n.integOpenKeys),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.controlDone),
            ),
          ],
        ),
      );
    } on Object catch (err) {
      if (mounted) showControlError(context, err);
    } finally {
      if (mounted) setState(() => _installing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(pluginCatalogProvider(_query));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.integPluginCatalog)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: TextField(
              key: const ValueKey('catalog-search'),
              decoration: InputDecoration(
                hintText: l10n.integPluginSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(DsRadius.field),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (s) => setState(() => _q = s.trim()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                for (final c in ['', ...pluginCategories]) ...[
                  DsFilterPill(
                    key: ValueKey('cat-${c.isEmpty ? 'all' : c}'),
                    label: c.isEmpty
                        ? l10n.integCatAll
                        : _categoryLabel(l10n, c),
                    selected: _category == c,
                    onTap: () => setState(() => _category = c),
                    height: 36,
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const IntegrationsRestartCard(),
          if (_installing != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: DsCard(
                key: const ValueKey('installing'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.integPluginInstalling(_installing!)),
                    const SizedBox(height: 8),
                    const DsProgressBar(),
                  ],
                ),
              ),
            ),
          Expanded(
            child: switch (value) {
              AsyncError(:final error) when !value.hasValue => ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(pluginCatalogProvider(_query)),
              ),
              AsyncData(value: final c) || AsyncLoading(value: final c?) =>
                c.entries.isEmpty
                    ? DsStateView(
                        icon: Icons.extension_outlined,
                        title: l10n.integPluginNone,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          0,
                          20,
                          DsSpacing.l,
                        ),
                        children: [
                          if (c.total > c.entries.length)
                            FieldHelp(
                              l10n.integPluginShowing(
                                c.entries.length,
                                c.total,
                              ),
                            ),
                          for (final (i, e) in c.entries.indexed)
                            _row(context, e, i == c.entries.length - 1),
                        ],
                      ),
              _ => DsStateView.loading(title: l10n.stateLoading),
            },
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, api.PluginCatalogEntry e, bool last) {
    final l10n = AppLocalizations.of(context);
    return ControlRow(
      key: ValueKey('catalog-${e.name}'),
      title: e.title,
      subtitle: [
        if (e.description.isNotEmpty) e.description,
        [
          switch (e.tier) {
            'official' => l10n.integTierOfficial,
            'verified' => l10n.integTierVerified,
            _ => l10n.integTierCommunity,
          },
          _categoryLabel(l10n, e.category),
          ?e.version,
          if (e.requiresEnv.isNotEmpty) l10n.integPluginNeedsKey,
        ].join(' · '),
      ].join('\n'),
      divider: !last,
      trailing: e.installed
          ? DsTag(
              e.updateAvailable
                  ? l10n.integUpdateAvailable
                  : l10n.integInstalled,
              tone: e.updateAvailable ? DsTone.warn : DsTone.ok,
            )
          : ControlPillButton(
              label: l10n.integInstall,
              onPressed: _installing == null ? () => _install(e) : null,
            ),
    );
  }
}
