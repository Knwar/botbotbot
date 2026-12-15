import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/runs_repository.dart';
import '../../../l10n/gen/app_localizations.dart';

/// A task's card: status, live steps and Stop (spec §8 "runs").
///
/// Pure: everything it shows comes from its arguments, so it renders the same
/// from Drift after a relaunch as it did live.
class RunCard extends StatelessWidget {
  const RunCard({
    super.key,
    required this.run,
    required this.steps,
    this.stopping = false,
    this.busyQueued = false,
    this.onStop,
  });

  final Run run;
  final List<RunStep> steps;

  /// Stop was pressed and the server has not confirmed yet.
  final bool stopping;

  /// The server answered busy to this run's creation (429, or 503 with
  /// `Retry-After`); it is sent again by itself.
  final bool busyQueued;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final terminal = RunStatus.isTerminal(run.status);
    final placeholder = isLocalRunId(run.runId);
    final canStop = !terminal && !placeholder && !stopping && onStop != null;
    return Card(
      key: ValueKey('run-card-${run.runId}'),
      margin: const EdgeInsets.symmetric(
        horizontal: DsSpacing.m,
        vertical: DsSpacing.s,
      ),
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    run.title ?? run.runId,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (canStop)
                  TextButton.icon(
                    key: const ValueKey('run-stop'),
                    onPressed: onStop,
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: Text(l10n.runStop),
                  ),
              ],
            ),
            const SizedBox(height: DsSpacing.xs),
            Text(
              _statusLabel(l10n),
              key: const ValueKey('run-status'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: _statusColor(theme),
              ),
            ),
            if (run.stepsTruncated) ...[
              const SizedBox(height: DsSpacing.s),
              Text(
                l10n.runStepsMissed,
                key: const ValueKey('run-steps-missed'),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: DsSpacing.s),
            if (steps.isEmpty)
              Text(l10n.runStepsEmpty, style: theme.textTheme.bodySmall)
            else
              for (final s in steps)
                Padding(
                  key: ValueKey('run-step-${s.seq}'),
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(s.label, style: theme.textTheme.bodyMedium),
                ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n) {
    if (busyQueued) return l10n.runStatusBusyQueued;
    if (stopping && !RunStatus.isTerminal(run.status)) return l10n.runStopping;
    if (isLocalRunId(run.runId) && run.status == RunStatus.running) {
      return l10n.runStatusQueued;
    }
    return switch (run.status) {
      RunStatus.running => l10n.runStatusRunning,
      RunStatus.waiting => l10n.runStatusWaiting,
      RunStatus.completed => l10n.runStatusCompleted,
      RunStatus.failed => l10n.runStatusFailed,
      RunStatus.stopped => l10n.runStatusStopped,
      _ => l10n.runStatusLost,
    };
  }

  Color? _statusColor(ThemeData theme) => switch (run.status) {
    RunStatus.failed || RunStatus.lost => theme.colorScheme.error,
    _ => null,
  };
}
