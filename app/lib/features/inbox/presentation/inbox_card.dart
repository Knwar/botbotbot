import 'dart:convert';

import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart';
import '../../../data/repositories/inbox_repository.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../application/inbox_providers.dart';
import 'inbox_payload.dart';

/// An inbox item as its card: ApprovalCard, ClarifyCard or a failure card.
/// The same widget serves the inbox list, a notification's deep link and the
/// inline card in chat (spec §8).
class InboxCard extends ConsumerStatefulWidget {
  const InboxCard({super.key, required this.item, this.now = DateTime.now});

  final InboxItem item;
  final DateTime Function() now;

  @override
  ConsumerState<InboxCard> createState() => _InboxCardState();
}

class _InboxCardState extends ConsumerState<InboxCard> {
  bool _busy = false;

  InboxItem get item => widget.item;

  DsCardState get _state => switch (item.status) {
    InboxStatus.pending =>
      item.answerable ? DsCardState.pending : DsCardState.unanswerable,
    InboxStatus.unanswerable => DsCardState.unanswerable,
    InboxStatus.expired => DsCardState.expired,
    _ => DsCardState.resolved,
  };

  /// Runs an action that can fail; the card stays usable and says so.
  Future<void> _run(Future<void> Function() action, {String? error}) async {
    setState(() => _busy = true);
    try {
      await action();
    } on Object {
      if (mounted && error != null) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(inboxActionsProvider);
    final payload = InboxPayload.parse(item.payload);
    final state = _state;
    final runAsTask = actions.runAsTask;
    final onRunAsTask = runAsTask == null
        ? null
        : () => _run(() => runAsTask(item));

    switch (item.kind) {
      case 'clarify':
        return DsClarifyCard(
          question: payload.question ?? item.summary,
          choices: [
            for (final c in payload.choices) DsClarifyChoice(c.id, c.label),
          ],
          state: state,
          busy: _busy,
          resolvedText: _resolvedText(l10n, payload),
          labels: DsClarifyLabels(
            heading: l10n.clarifyHeading,
            replyHint: l10n.clarifyReplyHint,
            send: l10n.clarifySend,
            expired: l10n.approvalExpired,
            retry: l10n.approvalRetry,
            unanswerable: l10n.approvalUnanswerable,
            runAsTask: l10n.approvalRunAsTask,
          ),
          onChoice: (id) => _run(() => actions.choose(item.id, id)),
          onAnswer: (text) => _run(() => actions.answer(item.id, text)),
          onRetry: () =>
              _run(() => actions.retry(item.id), error: l10n.inboxRetryFailed),
          onRunAsTask: onRunAsTask,
        );
      case 'failure':
        return _FailureCard(
          item: item,
          resolved: state == DsCardState.resolved,
          onDismiss: () => _run(() => actions.dismiss(item.id)),
        );
      default:
        return DsApprovalCard(
          summary: item.summary,
          inputs: [
            for (final i in payload.inputs)
              DsApprovalInput(i.label ?? l10n.approvalInputCommand, i.value),
            if (payload.description != null)
              DsApprovalInput(
                l10n.approvalInputDescription,
                payload.description!,
              ),
          ],
          highRisk: item.risk == 'high',
          expiresAt: item.expiresAt,
          state: state,
          busy: _busy,
          now: widget.now,
          resolvedText: _resolvedText(l10n, payload),
          labels: DsApprovalLabels(
            approvalHeading: l10n.approvalHeading,
            highRiskTitle: l10n.approvalHighRiskTitle,
            highRiskMessage: l10n.approvalHighRiskMessage,
            allowOnce: l10n.approvalAllowOnce,
            alwaysAllow: l10n.approvalAlwaysAllow,
            deny: l10n.approvalDeny,
            expired: l10n.approvalExpired,
            retry: l10n.approvalRetry,
            unanswerable: l10n.approvalUnanswerable,
            runAsTask: l10n.approvalRunAsTask,
            alwaysConfirmTitle: l10n.approvalAlwaysConfirmTitle,
            alwaysConfirmBody: l10n.approvalAlwaysConfirmBody,
            alwaysConfirmAction: l10n.approvalAlwaysConfirmAction,
            cancel: l10n.commonCancel,
            countdown: (d) => l10n.approvalCountdown(_mmss(d)),
            countdownSemantics: (d) =>
                l10n.approvalCountdownSemantics(d.inMinutes),
          ),
          onAllowOnce: () => _run(() => actions.allowOnce(item.id)),
          onAlwaysAllow: () => _run(() => actions.alwaysAllow(item.id)),
          onDeny: () => _run(() => actions.deny(item.id)),
          onRetry: () =>
              _run(() => actions.retry(item.id), error: l10n.inboxRetryFailed),
          onRunAsTask: onRunAsTask,
        );
    }
  }

  String _resolvedText(AppLocalizations l10n, InboxPayload payload) {
    if (item.status == InboxStatus.superseded) return l10n.approvalSuperseded;
    if (item.status == InboxStatus.dismissed) return l10n.failureDismissed;
    Object? r;
    try {
      r = item.resolution == null ? null : jsonDecode(item.resolution!);
    } on FormatException {
      r = null;
    }
    if (r is! Map) return l10n.approvalResolvedElsewhere;
    if (r['answer'] is String) return l10n.clarifyResolved('${r['answer']}');
    if (r['choiceId'] != null) {
      final id = '${r['choiceId']}';
      final label = payload.choices.where((c) => c.id == id).firstOrNull?.label;
      return l10n.clarifyResolved(label ?? id);
    }
    return switch (r['choice']) {
      'once' => l10n.approvalResolvedOnce,
      'session' => l10n.approvalResolvedSession,
      'always' => l10n.approvalResolvedAlways,
      'deny' => l10n.approvalResolvedDeny,
      _ => l10n.approvalResolvedElsewhere,
    };
  }

  static String _mmss(Duration d) {
    final s = d.inSeconds < 0 ? 0 : d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}

class _FailureCard extends StatelessWidget {
  const _FailureCard({
    required this.item,
    required this.resolved,
    required this.onDismiss,
  });

  final InboxItem item;
  final bool resolved;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: theme.colorScheme.error),
                  const SizedBox(width: DsSpacing.s),
                  Expanded(
                    child: Text(
                      l10n.failureHeading,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DsSpacing.s),
            Text(item.summary, style: theme.textTheme.titleMedium),
            const SizedBox(height: DsSpacing.m),
            if (resolved)
              Text(l10n.failureDismissed, style: theme.textTheme.titleSmall)
            else
              OutlinedButton(
                onPressed: onDismiss,
                child: Text(l10n.failureDismiss),
              ),
          ],
        ),
      ),
    );
  }
}
