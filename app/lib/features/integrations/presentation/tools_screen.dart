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

/// A bot's tools (Hermes toolsets): switch each on or off for chats from
/// the app, and open one to choose who provides it (voice, web search,
/// image generation...).
class ToolsScreen extends ConsumerStatefulWidget {
  const ToolsScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends ConsumerState<ToolsScreen> {
  late String? _bot = widget.botId;
  final _busy = <String>{};

  Future<void> _set(String bot, api.ToolsetSummary t, bool on) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy.add(t.name));
    try {
      final r = await manage(
        () => ref
            .read(apiClientProvider)
            .setBotToolEnabled(
              id: bot,
              toolset: t.name,
              body: api.SetBotToolEnabledRequest(enabled: on),
            ),
      );
      if (r.postSetupStarted != null && mounted) {
        showControlDone(context, l10n.integToolSetupStarted(t.label));
      }
      ref.invalidate(botToolsProvider(bot));
      await ref.read(botToolsProvider(bot).future);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(t.name));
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
      appBar: AppBar(title: Text(l10n.integTools)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotSelector(
            bots: bots,
            selected: bot,
            allowAll: false,
            onChanged: (b) => setState(() => _bot = b),
          ),
          Expanded(
            child: bot == null
                ? DsStateView.loading(title: l10n.stateLoading)
                : _list(context, bot),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, String bot) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(botToolsProvider(bot));
    return switch (value) {
      AsyncError(:final error) when !value.hasValue => ErrorStateView(
        error: error,
        onRetry: () => ref.invalidate(botToolsProvider(bot)),
      ),
      AsyncData(value: final tools) || AsyncLoading(value: final tools?) =>
        tools.isEmpty
            ? DsStateView(
                icon: Icons.handyman_outlined,
                title: l10n.integToolsEmpty,
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(botToolsProvider(bot)),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, DsSpacing.l),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        l10n.integToolsIntro,
                        style: TextStyle(
                          fontSize: 13,
                          color: DsPalette.of(context).textMuted,
                        ),
                      ),
                    ),
                    for (final (i, t) in tools.indexed)
                      ControlRow(
                        key: ValueKey('tool-${t.name}'),
                        title: t.label,
                        subtitle: [
                          if (t.description.isNotEmpty) t.description,
                          if (!t.configured) l10n.integToolNeedsSetup,
                        ].join(' · '),
                        subtitleColor: t.configured
                            ? null
                            : DsPalette.of(context).warn,
                        divider: i != tools.length - 1,
                        onTap: t.hasProviders
                            ? () => context.push(Routes.tool(bot, t.name))
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DsSwitch(
                              value: t.enabled,
                              label: t.label,
                              onChanged: _busy.contains(t.name)
                                  ? null
                                  : (on) => _set(bot, t, on),
                            ),
                            if (t.hasProviders)
                              Icon(
                                Icons.chevron_right_rounded,
                                color: DsPalette.of(context).textMuted,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
      _ => DsStateView.loading(title: l10n.stateLoading),
    };
  }
}
