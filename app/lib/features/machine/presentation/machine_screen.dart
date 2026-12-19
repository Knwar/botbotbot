import 'dart:async';

import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/auth/device_token_store.dart';
import '../../../data/remote/app_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../../shared/error_state_view.dart';
import '../application/machine_providers.dart';
import 'restart_gateway.dart';

/// How often a running health check is looked at again.
const healthPollInterval = Duration(seconds: 2);

/// Machines (design: Machines): every machine this phone added (tap one to
/// make it active, or forget it from its menu; a companion machine from
/// before is added again with a tap), and on the active one the gateway
/// (restart), the scheduler (on/off), the health check (`hermes doctor`)
/// and the logs.
class MachineScreen extends ConsumerStatefulWidget {
  const MachineScreen({super.key});

  @override
  ConsumerState<MachineScreen> createState() => _MachineScreenState();
}

class _MachineScreenState extends ConsumerState<MachineScreen> {
  bool _polling = false;
  bool _schedulerBusy = false;
  String? _switching;

  @override
  void initState() {
    super.initState();
    // A check started earlier (or elsewhere) is followed until it ends.
    ref.listenManual(machineProvider, (_, next) {
      if (next.value?.health.running ?? false) unawaited(_pollHealth());
    }, fireImmediately: true);
  }

  Future<void> _pollHealth() async {
    if (_polling) return;
    _polling = true;
    try {
      while (mounted) {
        await Future<void>.delayed(healthPollInterval);
        if (!mounted) break;
        final m = await ref.refresh(machineProvider.future);
        if (!m.health.running) break;
      }
    } on Object {
      // The section shows the error; polling stops.
    } finally {
      _polling = false;
    }
  }

  Future<void> _runHealthCheck() async {
    try {
      await manage(() => ref.read(apiClientProvider).runHealthCheck());
      ref.invalidate(machineProvider);
      unawaited(_pollHealth());
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    }
  }

  Future<void> _setScheduler(bool on) async {
    final l10n = AppLocalizations.of(context);
    if (!on &&
        !await confirmControlAction(
          context,
          title: l10n.controlSchedulerOffTitle,
          message: l10n.controlSchedulerOffMessage,
          confirmLabel: l10n.controlSchedulerOffConfirm,
        )) {
      return;
    }
    setState(() => _schedulerBusy = true);
    try {
      await manage(
        () => ref
            .read(apiClientProvider)
            .setScheduler(body: api.SchedulerUpdate(enabled: on)),
      );
      ref.invalidate(machineProvider);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _schedulerBusy = false);
    }
  }

  /// [m]'s name: the one it just reported, else the one kept, else its host.
  String _name(PairedMachine m) {
    final reported = m.url == ref.read(serverUrlProvider).value
        ? ref.read(machineProvider).value?.name
        : ref.read(machineProbeProvider(m.url)).value?.name;
    return reported ?? machineLabel(m);
  }

  /// Makes [m] the active machine; one whose sign-in ended is signed in to
  /// again instead, and a companion machine from before is added again.
  Future<void> _activate(PairedMachine m) async {
    if (m.companion) {
      await context.push(Routes.pair);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final name = _name(m);
    setState(() => _switching = m.url);
    try {
      final ok = await ref.read(machineSwitcherProvider).activate(m.url);
      if (!mounted) return;
      if (ok) {
        showControlDone(context, l10n.controlMachineSwitched(name));
      } else {
        await context.push(Routes.signInAgain(m.url));
      }
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _switching = null);
    }
  }

  Future<void> _forget(PairedMachine m) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmControlAction(
      context,
      title: l10n.controlMachineForgetTitle(_name(m)),
      message: l10n.controlMachineForgetMessage,
      confirmLabel: l10n.controlMachineForget,
    );
    if (!ok) return;
    try {
      await ref.read(machineSwitcherProvider).forget(m.url);
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final machine = ref.watch(machineProvider);
    final url = ref.watch(serverUrlProvider).value;
    final paired = ref.watch(pairedMachinesProvider).value ?? const [];
    final machines = [
      if (url != null && !paired.any((m) => m.url == url))
        PairedMachine(url: url),
      ...paired,
    ];
    final activeName =
        machine.value?.name ??
        machines.where((m) => m.url == url).map(machineLabel).firstOrNull ??
        '';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.controlMachinesTitle)),
      body: RefreshIndicator(
        onRefresh: () async {
          for (final m in machines) {
            ref.invalidate(machineProbeProvider(m.url));
          }
          await ref
              .refresh(machineProvider.future)
              .then<void>((_) {}, onError: (_) {});
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, DsSpacing.l),
          children: [
            for (final m in machines) ...[
              if (m.url == url)
                _ActiveMachineTile(
                  machine: m,
                  state: machine,
                  onForget: () => _forget(m),
                )
              else
                _OtherMachineTile(
                  machine: m,
                  busy: _switching == m.url,
                  onTap: _switching == null ? () => _activate(m) : null,
                  onForget: () => _forget(m),
                ),
              const SizedBox(height: DsSpacing.s),
            ],
            if (url != null) ...[
              DsSectionLabel(l10n.controlMachineOn(activeName)),
              ...switch (machine) {
                AsyncData(value: final m) => _rows(context, m),
                AsyncError(:final error) => [
                  SizedBox(
                    height: 320,
                    child: ErrorStateView(
                      error: error,
                      onRetry: () => ref.invalidate(machineProvider),
                    ),
                  ),
                ],
                _ => [
                  const Padding(
                    padding: EdgeInsets.all(DsSpacing.l),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              },
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: OutlinedButton.icon(
            onPressed: () => context.push(Routes.pair),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.controlMachineAdd),
          ),
        ),
      ),
    );
  }

  List<Widget> _rows(BuildContext context, api.Machine m) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final health = m.health;
    final checkedAt = health.checkedAt == null
        ? null
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(health.checkedAt!.toLocal()),
          );
    final passed = health.passed ?? false;
    return [
      ControlRow(
        title: l10n.controlGateway,
        subtitle: l10n.controlGatewayState(m.gateway.state),
        subtitleColor: m.gateway.running ? p.ok : p.warn,
        trailing: ControlPillButton(
          label: l10n.controlRestart,
          onPressed: () => confirmAndRestartGateway(context, ref),
        ),
      ),
      ControlRow(
        title: l10n.controlScheduler,
        subtitle: m.scheduler.enabled
            ? l10n.controlSchedulerOn(
                l10n.controlJobs(m.scheduler.jobs),
                m.scheduler.tickSeconds,
              )
            : l10n.controlSchedulerOff,
        trailing: DsSwitch(
          value: m.scheduler.enabled,
          label: l10n.controlScheduler,
          onChanged: _schedulerBusy ? null : _setScheduler,
        ),
      ),
      ControlRow(
        title: l10n.controlHealth,
        subtitle: health.running
            ? l10n.controlHealthRunning
            : checkedAt == null
            ? l10n.controlHealthNever
            : passed
            ? l10n.controlHealthPassed(checkedAt)
            : l10n.controlHealthIssues(health.issues.length, checkedAt),
        subtitleColor: health.running || checkedAt == null
            ? null
            : passed
            ? p.ok
            : p.warn,
        trailing: ControlPillButton(
          label: l10n.controlHealthRun,
          onPressed: health.running ? null : _runHealthCheck,
        ),
      ),
      if (!health.running && health.issues.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: DsSpacing.s),
          child: DsCard(
            tone: DsTone.warn,
            header: l10n.controlHealthIssuesHeader,
            headerIcon: Icons.warning_amber_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final issue in health.issues)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      l10n.controlBullet(issue),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
              ],
            ),
          ),
        ),
      DsNavRow(label: l10n.controlLogs, onTap: () => context.push(Routes.logs)),
      DsNavRow(
        label: l10n.controlHermesVersion,
        value: m.hermesVersion,
        monoValue: true,
        divider: false,
      ),
    ];
  }
}

/// The active machine: its state comes from the full `GET /machine`.
class _ActiveMachineTile extends StatelessWidget {
  const _ActiveMachineTile({
    required this.machine,
    required this.state,
    required this.onForget,
  });

  final PairedMachine machine;
  final AsyncValue<api.Machine> state;
  final VoidCallback onForget;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MachineTile(
      name: state.value?.name ?? machineLabel(machine),
      // An error shows at once, also while the provider retries.
      status: switch (state) {
        AsyncValue(value: final m?) => l10n.controlMachineOnlineBots(m.bots),
        AsyncValue(:final error?) =>
          error is OfflineError
              ? l10n.controlMachineOffline
              : l10n.controlMachineUnreachable,
        _ => l10n.controlMachineChecking,
      },
      tone: switch (state) {
        AsyncValue(hasValue: true) => DsTone.ok,
        AsyncValue(hasError: true) => DsTone.danger,
        _ => DsTone.neutral,
      },
      active: true,
      onForget: onForget,
    );
  }
}

/// A machine that is not active: probed on its own, with its own sign-in.
class _OtherMachineTile extends ConsumerWidget {
  const _OtherMachineTile({
    required this.machine,
    required this.busy,
    required this.onTap,
    required this.onForget,
  });

  final PairedMachine machine;
  final bool busy;
  final VoidCallback? onTap;
  final VoidCallback onForget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final probe = ref.watch(machineProbeProvider(machine.url));
    final p = probe.value;
    return MachineTile(
      name: p?.name ?? machineLabel(machine),
      status: busy
          ? l10n.controlMachineSwitching
          : switch (p?.reach) {
              null => l10n.controlMachineChecking,
              MachineReach.online => l10n.controlMachineOnlineBots(
                p!.bots ?? 0,
              ),
              MachineReach.reachable => l10n.controlMachineOnline,
              MachineReach.signedOut => l10n.controlMachineSignedOut,
              MachineReach.companion => l10n.controlMachineAddAgain,
              MachineReach.offline => l10n.controlMachineOffline,
            },
      tone: switch (p?.reach) {
        MachineReach.online || MachineReach.reachable => DsTone.ok,
        MachineReach.signedOut || MachineReach.companion => DsTone.warn,
        MachineReach.offline => DsTone.danger,
        null => DsTone.neutral,
      },
      active: false,
      onTap: onTap,
      onForget: onForget,
    );
  }
}

/// One machine: a status light, its name and state, "Active" on the one in
/// use, and a menu to forget it.
class MachineTile extends StatelessWidget {
  const MachineTile({
    super.key,
    required this.name,
    required this.status,
    required this.tone,
    required this.active,
    this.onTap,
    this.onForget,
  });

  final String name;
  final String status;
  final DsTone tone;
  final bool active;
  final VoidCallback? onTap;
  final VoidCallback? onForget;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final statusColor = switch (tone) {
      DsTone.danger || DsTone.warn => dsToneColor(p, tone),
      _ => p.textMuted,
    };
    return Semantics(
      selected: active,
      button: onTap != null,
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.card),
          side: BorderSide(color: active ? p.accent : p.surface, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
            child: Row(
              children: [
                DsStatusDot(tone: tone, size: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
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
                        style: TextStyle(fontSize: 13, color: statusColor),
                      ),
                    ],
                  ),
                ),
                if (active)
                  Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      l10n.controlMachineActive,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.onAccent,
                      ),
                    ),
                  ),
                if (onForget != null)
                  PopupMenuButton<VoidCallback>(
                    tooltip: l10n.controlMachineMenu,
                    icon: Icon(Icons.more_vert_rounded, color: p.textMuted),
                    // Called once the menu is closed, so it can open a dialog.
                    onSelected: (action) => action(),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: onForget,
                        child: Text(l10n.controlMachineForget),
                      ),
                    ],
                  )
                else
                  const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
