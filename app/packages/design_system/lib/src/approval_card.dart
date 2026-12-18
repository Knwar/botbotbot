import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Where an inbox card is in its life (spec §3 statuses, as the UI sees them).
enum DsCardState {
  /// Waiting for the user's answer.
  pending,

  /// The time ran out, or the server said so. Shows Retry.
  expired,

  /// Answered (here, or on another device).
  resolved,

  /// No route to answer it from the phone (spec §6): explanation and
  /// "Run as task" only.
  unanswerable,
}

/// One named input of the action an approval asks about.
class DsApprovalInput {
  const DsApprovalInput(this.label, this.value);
  final String label;
  final String value;
}

/// Every string of [DsApprovalCard]. The design system holds no strings: the
/// app builds this from its ARB file.
class DsApprovalLabels {
  const DsApprovalLabels({
    required this.approvalHeading,
    required this.highRiskTitle,
    required this.highRiskMessage,
    required this.allowOnce,
    required this.alwaysAllow,
    required this.deny,
    required this.expired,
    required this.retry,
    required this.unanswerable,
    required this.runAsTask,
    required this.alwaysConfirmTitle,
    required this.alwaysConfirmBody,
    required this.alwaysConfirmAction,
    required this.cancel,
    required this.countdown,
    required this.countdownSemantics,
  });

  /// "Approval needed": the card's heading.
  final String approvalHeading;
  final String highRiskTitle;
  final String highRiskMessage;
  final String allowOnce;
  final String alwaysAllow;
  final String deny;

  /// "Expired".
  final String expired;
  final String retry;

  /// The explanation shown for an unanswerable item.
  final String unanswerable;
  final String runAsTask;
  final String alwaysConfirmTitle;
  final String alwaysConfirmBody;
  final String alwaysConfirmAction;
  final String cancel;

  /// The visible countdown, e.g. "Expires in 4:59".
  final String Function(Duration remaining) countdown;

  /// What a screen reader says about the time left: coarse (whole minutes), so
  /// it does not change every second.
  final String Function(Duration remaining) countdownSemantics;
}

/// The core component of the app: an agent asks permission to do something.
///
/// Shows the action and its inputs, a risk warning when [highRisk], a
/// countdown to [expiresAt], and Allow once / Always allow / Deny. Always
/// allow asks for confirmation first, because it creates a lasting rule.
/// When the countdown ends the card turns itself into the Expired state.
class DsApprovalCard extends StatefulWidget {
  const DsApprovalCard({
    super.key,
    required this.summary,
    required this.labels,
    this.inputs = const [],
    this.highRisk = false,
    this.expiresAt,
    this.state = DsCardState.pending,
    this.resolvedText,
    this.busy = false,
    this.onAllowOnce,
    this.onAlwaysAllow,
    this.onDeny,
    this.onRetry,
    this.onRunAsTask,
    this.now = DateTime.now,
  });

  /// What the agent wants to do, in one line.
  final String summary;
  final List<DsApprovalInput> inputs;
  final bool highRisk;
  final DateTime? expiresAt;
  final DsCardState state;

  /// For [DsCardState.resolved]: what was chosen ("Allowed once", ...).
  final String? resolvedText;

  /// An answer is being sent: the buttons are off.
  final bool busy;
  final DsApprovalLabels labels;
  final VoidCallback? onAllowOnce;
  final VoidCallback? onAlwaysAllow;
  final VoidCallback? onDeny;
  final VoidCallback? onRetry;
  final VoidCallback? onRunAsTask;

  /// The clock, replaceable in tests.
  final DateTime Function() now;

  @override
  State<DsApprovalCard> createState() => _DsApprovalCardState();
}

class _DsApprovalCardState extends State<DsApprovalCard> {
  Timer? _timer;
  bool _announced = false;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(DsApprovalCard old) {
    super.didUpdateWidget(old);
    _syncTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration? get _remaining => widget.expiresAt?.difference(widget.now());

  DsCardState get _effective {
    if (widget.state == DsCardState.pending) {
      final r = _remaining;
      if (r != null && r <= Duration.zero) return DsCardState.expired;
    }
    return widget.state;
  }

  void _syncTimer() {
    final ticking =
        widget.expiresAt != null && _effective == DsCardState.pending;
    if (ticking && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (_effective != DsCardState.pending) {
          _timer?.cancel();
          _timer = null;
        }
      });
    } else if (!ticking) {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _confirmAlways() async {
    final l = widget.labels;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.alwaysConfirmTitle),
        content: Text(l.alwaysConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.alwaysConfirmAction),
          ),
        ],
      ),
    );
    if (ok == true) widget.onAlwaysAllow?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = widget.labels;
    final state = _effective;
    final high = widget.highRisk;
    final remaining = _remaining;

    if (state == DsCardState.expired &&
        widget.state == DsCardState.pending &&
        !_announced) {
      // The countdown ran out while the card was on screen: say so once.
      _announced = true;
      final view = View.of(context);
      final direction = Directionality.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SemanticsService.sendAnnouncement(view, l.expired, direction);
      });
    }

    final p = DsPalette.of(context);
    // Anything that waits on the user is amber; a high-risk one also says why.
    final warn = state == DsCardState.pending;
    final headColor = warn ? p.warn : p.textMuted;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Card(
        color: warn ? p.warnSurface : p.chrome,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.card),
          side: BorderSide(color: warn ? p.warnBorder : p.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 15,
                      color: headColor,
                    ),
                    const SizedBox(width: DsSpacing.s),
                    Expanded(
                      child: Text(
                        l.approvalHeading.toUpperCase(),
                        style: DsTheme.sectionLabel(context)
                            .copyWith(color: headColor),
                      ),
                    ),
                  ],
                ),
              ),
              if (high && state != DsCardState.resolved) ...[
                const SizedBox(height: 10),
                _RiskBanner(title: l.highRiskTitle, message: l.highRiskMessage),
              ],
              const SizedBox(height: 10),
              Text(
                widget.summary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (widget.inputs.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final i in widget.inputs)
                  _InputRow(input: i, showLabel: widget.inputs.length > 1),
              ],
              const SizedBox(height: 10),
              _footer(context, state, remaining),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footer(BuildContext context, DsCardState state, Duration? remaining) {
    final theme = Theme.of(context);
    final l = widget.labels;
    switch (state) {
      case DsCardState.pending:
        final enabled = !widget.busy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (remaining != null) ...[
              Semantics(
                label: l.countdownSemantics(remaining),
                excludeSemantics: true,
                child: Text(
                  l.countdown(remaining),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: DsSpacing.s),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: DsPalette.of(context).text,
                      foregroundColor: DsPalette.of(context).background,
                    ),
                    onPressed: enabled ? widget.onAllowOnce : null,
                    child: Text(l.allowOnce),
                  ),
                ),
                const SizedBox(width: DsSpacing.s),
                Expanded(
                  child: OutlinedButton(
                    onPressed: enabled ? widget.onDeny : null,
                    child: Text(l.deny),
                  ),
                ),
              ],
            ),
            if (widget.onAlwaysAllow != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: DsPalette.of(context).textMuted,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: enabled ? _confirmAlways : null,
                  child: Text(l.alwaysAllow),
                ),
              ),
          ],
        );
      case DsCardState.expired:
        return Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(Icons.timer_off_outlined, color: theme.colorScheme.outline),
              const SizedBox(width: DsSpacing.s),
              Expanded(
                child: Text(l.expired, style: theme.textTheme.titleSmall),
              ),
              if (widget.onRetry != null)
                OutlinedButton(
                  onPressed: widget.busy ? null : widget.onRetry,
                  child: Text(l.retry),
                ),
            ],
          ),
        );
      case DsCardState.resolved:
        return Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: DsSpacing.s),
              Expanded(
                child: Text(
                  widget.resolvedText ?? '',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        );
      case DsCardState.unanswerable:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.unanswerable, style: theme.textTheme.bodyMedium),
            if (widget.onRunAsTask != null) ...[
              const SizedBox(height: DsSpacing.s),
              FilledButton(
                onPressed: widget.onRunAsTask,
                child: Text(l.runAsTask),
              ),
            ],
          ],
        );
    }
  }
}

class _RiskBanner extends StatelessWidget {
  const _RiskBanner({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = DsPalette.of(context);
    final fg = p.warn;
    // Not colour alone: an icon and a spoken title carry the warning too.
    return Container(
      padding: const EdgeInsets.all(DsSpacing.s),
      decoration: BoxDecoration(
        color: p.warn.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(DsRadius.chip),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(Icons.warning_amber_rounded, color: fg)),
          const SizedBox(width: DsSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(color: fg),
                ),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  const _InputRow({required this.input, this.showLabel = true});
  final DsApprovalInput input;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showLabel) ...[
            Text(input.label, style: theme.textTheme.labelSmall),
            const SizedBox(height: DsSpacing.xs),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: DsPalette.of(context).background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(input.value, style: DsTheme.mono(context)),
          ),
        ],
      ),
    );
  }
}
