import 'package:material_ui/material_ui.dart';

import 'approval_card.dart';
import 'theme.dart';
import 'tokens.dart';

/// One choice of a clarify request.
class DsClarifyChoice {
  const DsClarifyChoice(this.id, this.label);
  final String id;
  final String label;
}

/// Every string of [DsClarifyCard].
class DsClarifyLabels {
  const DsClarifyLabels({
    required this.heading,
    required this.replyHint,
    required this.send,
    required this.expired,
    required this.retry,
    required this.unanswerable,
    required this.runAsTask,
  });

  final String heading;
  final String replyHint;
  final String send;
  final String expired;
  final String retry;
  final String unanswerable;
  final String runAsTask;
}

/// The agent asks a question: answer with a choice chip, or free text.
class DsClarifyCard extends StatefulWidget {
  const DsClarifyCard({
    super.key,
    required this.question,
    required this.labels,
    this.choices = const [],
    this.state = DsCardState.pending,
    this.resolvedText,
    this.busy = false,
    this.onChoice,
    this.onAnswer,
    this.onRetry,
    this.onRunAsTask,
  });

  final String question;
  final List<DsClarifyChoice> choices;
  final DsCardState state;

  /// For [DsCardState.resolved]: the answer that was given.
  final String? resolvedText;
  final bool busy;
  final DsClarifyLabels labels;
  final ValueChanged<String>? onChoice;
  final ValueChanged<String>? onAnswer;
  final VoidCallback? onRetry;
  final VoidCallback? onRunAsTask;

  @override
  State<DsClarifyCard> createState() => _DsClarifyCardState();
}

class _DsClarifyCardState extends State<DsClarifyCard> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onAnswer?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = widget.labels;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      // Shaped like the bot's own message: the question is its turn.
      child: Card(
        color: DsPalette.of(context).surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(DsRadius.bubble),
            topRight: Radius.circular(DsRadius.bubble),
            bottomRight: Radius.circular(DsRadius.bubble),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Row(
                  children: [
                    Icon(
                      Icons.help_outline,
                      size: 15,
                      color: DsPalette.of(context).textMuted,
                    ),
                    const SizedBox(width: DsSpacing.s),
                    Expanded(
                      child: Text(
                        l.heading.toUpperCase(),
                        style: DsTheme.sectionLabel(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.s),
              Text(
                widget.question,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 10),
              _body(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final l = widget.labels;
    switch (widget.state) {
      case DsCardState.pending:
        final enabled = !widget.busy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.choices.isNotEmpty)
              Wrap(
                spacing: DsSpacing.s,
                runSpacing: DsSpacing.s,
                children: [
                  for (final (i, c) in widget.choices.indexed)
                    if (i == widget.choices.length - 1 &&
                        widget.choices.length > 1)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(44, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: enabled && widget.onChoice != null
                            ? () => widget.onChoice!(c.id)
                            : null,
                        child: Text(c.label),
                      )
                    else
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: enabled && widget.onChoice != null
                            ? () => widget.onChoice!(c.id)
                            : null,
                        child: Text(c.label),
                      ),
                ],
              )
            else ...[
              TextField(
                controller: _controller,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(labelText: l.replyHint),
              ),
              const SizedBox(height: DsSpacing.s),
              FilledButton(
                onPressed: enabled && widget.onAnswer != null ? _send : null,
                child: Text(l.send),
              ),
            ],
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
