import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/integrations_providers.dart';
import 'integrations_widgets.dart';

/// A bot's memory provider (Hermes's memory plugins): which one it uses,
/// beside the built-in memory, each one's state, and more from the plugin
/// catalog. A change takes a gateway restart.
class MemoryProvidersScreen extends ConsumerStatefulWidget {
  const MemoryProvidersScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<MemoryProvidersScreen> createState() =>
      _MemoryProvidersScreenState();
}

class _MemoryProvidersScreenState extends ConsumerState<MemoryProvidersScreen> {
  late String? _bot = widget.botId;
  bool _busy = false;

  Future<void> _use(String bot, String provider) async {
    setState(() => _busy = true);
    try {
      final r = await manage(
        () => ref
            .read(apiClientProvider)
            .setMemoryProvider(
              id: bot,
              body: api.SetMemoryProviderRequest(provider: provider),
            ),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(memoryProvidersProvider(bot));
      await ref.read(memoryProvidersProvider(bot).future);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider).value ?? const <api.Bot>[];
    final bot =
        _bot ??
        (bots.any((b) => b.id == 'default') ? 'default' : bots.firstOrNull?.id);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.integMemoryProviders)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotSelector(
            bots: bots,
            selected: bot,
            allowAll: false,
            onChanged: (b) => setState(() => _bot = b),
          ),
          const IntegrationsRestartCard(),
          Expanded(
            child: bot == null
                ? DsStateView.loading(title: l10n.stateLoading)
                : _list(context, bot),
          ),
        ],
      ),
    );
  }

  String _state(AppLocalizations l10n, api.MemoryProvider p) =>
      switch (p.status) {
        api.MemoryProviderStatus.ready => l10n.integMemoryReady,
        api.MemoryProviderStatus.needsConfig => l10n.integMemoryNeedsConfig,
        api.MemoryProviderStatus.unavailable =>
          p.dependenciesInstalled
              ? l10n.integMemoryUnavailable
              : l10n.integMemoryNeedsInstall,
        api.MemoryProviderStatus.missing => l10n.integMemoryMissing,
      };

  Widget _radio(bool on) => Icon(
    on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
    color: on ? DsPalette.of(context).accent : DsPalette.of(context).textMuted,
  );

  Widget _list(BuildContext context, String bot) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final value = ref.watch(memoryProvidersProvider(bot));
    return switch (value) {
      AsyncError(:final error) when !value.hasValue => ErrorStateView(
        error: error,
        onRetry: () => ref.invalidate(memoryProvidersProvider(bot)),
      ),
      AsyncData(value: final m) ||
      AsyncLoading(value: final m?) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(memoryProvidersProvider(bot)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, DsSpacing.l),
          children: [
            Text(
              l10n.integMemoryIntro,
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
            const SizedBox(height: 8),
            ControlRow(
              key: const ValueKey('memory-builtin'),
              title: l10n.integMemoryBuiltIn,
              subtitle: l10n.integMemoryBuiltInHint,
              onTap: _busy || m.active.isEmpty ? null : () => _use(bot, ''),
              trailing: _radio(m.active.isEmpty),
            ),
            for (final (i, pr) in m.providers.indexed)
              ControlRow(
                key: ValueKey('memory-${pr.name}'),
                title: pr.name,
                monoTitle: true,
                subtitle: [
                  if (pr.description.isNotEmpty) pr.description,
                  _state(l10n, pr),
                ].join('\n'),
                divider: i != m.providers.length - 1,
                onTap: () => context.push(Routes.memoryProvider(bot, pr.name)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pr.name == m.active)
                      DsTag(l10n.integInUse, tone: DsTone.ok),
                    Icon(Icons.chevron_right_rounded, color: p.textMuted),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const ValueKey('memory-more'),
              onPressed: () async {
                await context.push(Routes.pluginCatalog(category: 'memory'));
                ref.invalidate(memoryProvidersProvider(bot));
              },
              child: Text(l10n.integMemoryMore),
            ),
          ],
        ),
      ),
      _ => DsStateView.loading(title: l10n.stateLoading),
    };
  }
}
