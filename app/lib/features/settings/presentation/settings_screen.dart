import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/flavor/flavor.dart';
import '../../../core/push/push_provider.dart';
import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../capabilities/application/capabilities_providers.dart';
import '../../hermes/application/hermes_providers.dart';
import '../../machine/application/machine_providers.dart';
import '../../models/application/models_providers.dart';
import '../../shared/bot_avatar.dart';
import '../application/appearance.dart';
import 'appearance_sheet.dart';

/// The Settings tab (design: Settings): the machine, what Hermes runs with
/// (models, skills, keys, memory, config, gateway) with live values, and this
/// app's own settings (notifications, devices, appearance and lock).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final flavor = ref.watch(flavorProvider);
    final push = ref.watch(pushStatusProvider);
    final machine = ref.watch(machineProvider);
    final models = ref.watch(modelsProvider).value;
    final skills = ref.watch(skillsProvider).value;
    final mcp = ref.watch(mcpServersProvider).value;
    final keys = ref.watch(keysProvider).value;
    final theme = ref.watch(appearanceThemeProvider);
    final url = ref.watch(serverUrlProvider).value;
    final hermes = ref.watch(hermesConnectionProvider).value;

    final connections = [
      ...?machine.value?.gateway.platforms.map((p) => p.name),
      ...?mcp?.where((s) => s.enabledFor.isNotEmpty).map((s) => s.name),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(hermesConnectionProvider)
              ..invalidate(machineProvider)
              ..invalidate(modelsProvider)
              ..invalidate(skillsProvider)
              ..invalidate(mcpServersProvider)
              ..invalidate(keysProvider);
            await ref
                .read(machineProvider.future)
                .then<void>((_) {}, onError: (_) {});
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: DsSpacing.l),
            children: [
              DsScreenTitle(l10n.settingsTitle),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MachineCard(machine: machine, url: url),
                    DsSectionLabel(l10n.controlSettingsHermes),
                    DsNavRow(
                      label: l10n.hermesSettingsRow,
                      value: hermes == null
                          ? null
                          : hermes.signIn?.signedIn == false
                          ? l10n.hermesSettingsSignIn
                          : missingChecks(hermes) > 0
                          ? l10n.hermesSettingsToFix(missingChecks(hermes))
                          : l10n.hermesSettingsAllSet,
                      valueColor:
                          hermes != null &&
                              (hermes.signIn?.signedIn == false ||
                                  missingChecks(hermes) > 0)
                          ? DsPalette.of(context).warn
                          : null,
                      onTap: () => context.push(Routes.yourHermes),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsModels,
                      value: models?.default2.model,
                      monoValue: true,
                      onTap: () => context.push(Routes.models),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsSkills,
                      value: skills == null
                          ? null
                          : l10n.controlSettingsSkillsOn(
                              skills
                                  .where((s) => s.enabledFor.isNotEmpty)
                                  .length,
                            ),
                      onTap: () => context.push(Routes.capabilities()),
                    ),
                    DsNavRow(
                      key: const ValueKey('settings-integrations'),
                      label: l10n.integTitle,
                      value: machine.hasValue || mcp != null
                          ? (connections.isEmpty
                                ? l10n.controlSettingsNone
                                : connections.join(', '))
                          : null,
                      onTap: () => context.push(Routes.integrations()),
                    ),
                    DsNavRow(
                      key: const ValueKey('settings-webhooks'),
                      label: l10n.webhooksTitle,
                      onTap: () => context.push(Routes.webhooks()),
                    ),
                    DsNavRow(
                      key: const ValueKey('settings-library'),
                      label: l10n.libraryTitle,
                      onTap: () => context.push(Routes.library()),
                    ),
                    DsNavRow(
                      key: const ValueKey('settings-usage'),
                      label: l10n.usageTitle,
                      onTap: () => context.push(Routes.usage()),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsKeys,
                      value: keys == null
                          ? null
                          : l10n.controlSettingsKeysStored(
                              keys.where((k) => k.isSet).length,
                            ),
                      onTap: () => context.push(Routes.modelsKeys),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsMemory,
                      value: l10n.controlSettingsMemoryValue,
                      onTap: () => _pickBotForMemory(context),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsConfig,
                      monoLabel: true,
                      value: l10n.controlSettingsConfigValue,
                      onTap: () => context.push(Routes.config),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsGateway,
                      value: machine.value == null
                          ? null
                          : l10n.controlJobs(machine.value!.scheduler.jobs),
                      divider: false,
                      onTap: () => context.push(Routes.machine),
                    ),
                    DsSectionLabel(l10n.controlSettingsThisApp),
                    DsNavRow(
                      label: l10n.settingsPush,
                      value: l10n.pushStatus(push.name),
                      onTap: () => context.push(Routes.pushSetup),
                    ),
                    DsNavRow(
                      label: l10n.settingsDevices,
                      onTap: () => context.push(Routes.devices),
                    ),
                    DsNavRow(
                      label: l10n.controlSettingsAppearance,
                      value: l10n.controlTheme(theme.name),
                      divider: false,
                      onTap: () => showAppearanceSheet(context),
                    ),
                    DsSectionLabel(l10n.controlSettingsAbout),
                    DsNavRow(
                      label: l10n.settingsServer,
                      value: url ?? l10n.settingsNoServer,
                      monoValue: url != null,
                    ),
                    DsNavRow(
                      label: l10n.settingsBuild,
                      value: l10n.flavorName(flavor.name),
                      divider: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Memory is kept per bot: pick one, then open its profile.
  Future<void> _pickBotForMemory(BuildContext context) async {
    final botId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _BotPicker(),
    );
    if (botId != null && context.mounted) {
      await context.push(Routes.botProfile(botId));
    }
  }
}

/// The paired machine: its name and whether it and its gateway are up.
class _MachineCard extends StatelessWidget {
  const _MachineCard({required this.machine, required this.url});

  final AsyncValue<api.Machine> machine;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final m = machine.value;
    // An error shows at once, also while the provider retries.
    final (String status, DsTone tone) = switch (machine) {
      AsyncValue(value: final m?) => (
        l10n.controlSettingsMachineOnline(m.gateway.state),
        m.gateway.running ? DsTone.ok : DsTone.warn,
      ),
      AsyncValue(:final error?) => (
        error is OfflineError
            ? l10n.controlMachineOffline
            : l10n.controlMachineUnreachable,
        DsTone.danger,
      ),
      _ => (l10n.controlMachineChecking, DsTone.neutral),
    };
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(DsRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(DsRadius.card),
        onTap: () => context.push(Routes.machine),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              DsIconTile(icon: Icons.computer_rounded, tone: tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m?.name ?? (url == null ? '' : serverHost(url!)),
                      style: DsTheme.mono(
                        context,
                        size: 15,
                        weight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 13,
                        color: tone == DsTone.neutral
                            ? p.textMuted
                            : dsToneColor(p, tone),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                l10n.controlSettingsSwitch,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bots, to open one's memory.
class _BotPicker extends ConsumerWidget {
  const _BotPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(botsProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.controlMemoryPickTitle,
              style: DsTheme.display(
                context,
                size: 20,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: DsSpacing.s),
            switch (bots) {
              AsyncData(value: final list) => Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final b in list)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                        ),
                        leading: BotAvatar(bot: b, size: 36),
                        title: Text(b.displayName),
                        subtitle: b.role == null ? null : Text(b.role!),
                        onTap: () => Navigator.pop(context, b.id),
                      ),
                  ],
                ),
              ),
              AsyncError() => Padding(
                padding: const EdgeInsets.all(DsSpacing.m),
                child: Text(l10n.controlLoadFailed),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(DsSpacing.m),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }
}
