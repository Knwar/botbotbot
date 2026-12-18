import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import 'task_format.dart';

/// One run in a task's thread: running (with its todo progress when the
/// bot keeps one), done (its answer as markdown), failed (the error and
/// Retry) or silent ("Nothing new", nobody was told).
class TaskRunTile extends StatelessWidget {
  const TaskRunTile({
    super.key,
    required this.run,
    this.step,
    this.steps,
    this.onRetry,
  });

  final api.TaskRun run;

  /// Progress of a running run ("step 4 of 9"), when known.
  final int? step;
  final int? steps;

  /// Runs the task again (a failed run's Retry).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final time = taskClock(context, run.startedAt);
    final body = TextStyle(fontSize: 14, height: 1.45, color: p.text);

    Widget status(IconData icon, String text, Color color) => Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );

    Widget summary(Color color) =>
        GptMarkdown(run.summary!.trim(), style: body.copyWith(color: color));

    switch (run.status) {
      case api.TaskRunStatus.running:
        final known = step != null && steps != null && steps! > 0;
        return _Box(
          background: p.surface,
          border: p.border,
          children: [
            status(
              Icons.autorenew_rounded,
              known
                  ? l10n.tasksRunStep(time, step!, steps!)
                  : l10n.tasksRunRunning(time),
              p.ok,
            ),
            DsProgressBar(value: known ? (step! / steps!).clamp(0, 1) : null),
          ],
        );
      case api.TaskRunStatus.done:
        final d = run.durationSec;
        return _Box(
          background: p.surface,
          border: p.surface,
          children: [
            status(
              Icons.check_rounded,
              d == null
                  ? l10n.tasksRunDoneShort(time)
                  : l10n.tasksRunDone(
                      time,
                      taskDuration(context, Duration(seconds: d)),
                    ),
              p.ok,
            ),
            if (run.summary?.trim().isNotEmpty ?? false) summary(p.text),
          ],
        );
      case api.TaskRunStatus.failed:
        return _Box(
          background: p.dangerSurface,
          border: p.dangerBorder,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      status(
                        Icons.close_rounded,
                        l10n.tasksRunFailed(time),
                        p.danger,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        run.error?.trim().isNotEmpty ?? false
                            ? run.error!.trim()
                            : l10n.tasksRunFailedNoError,
                        style: body,
                      ),
                    ],
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(width: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.danger,
                      side: BorderSide(color: p.danger),
                      minimumSize: const Size(64, 40),
                    ),
                    onPressed: onRetry,
                    child: Text(l10n.tasksRetry),
                  ),
                ],
              ],
            ),
          ],
        );
      case api.TaskRunStatus.silent:
        return _Box(
          background: null,
          border: p.borderStrong,
          children: [
            status(
              Icons.remove_rounded,
              l10n.tasksRunSilent(time),
              p.textMuted,
            ),
            if (run.summary?.trim().isNotEmpty ?? false)
              summary(p.textMuted)
            else
              Text(
                l10n.tasksRunSilentBody,
                style: body.copyWith(color: p.textMuted),
              ),
          ],
        );
    }
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.background,
    required this.border,
    required this.children,
  });

  final Color? background;
  final Color border;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(DsRadius.card),
      border: Border.all(color: border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: children,
    ),
  );
}
