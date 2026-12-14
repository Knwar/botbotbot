import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// A centred full-screen message for a screen's loading, empty, error and
/// offline states (spec §8: every screen has all four).
///
/// The design system holds no strings: callers pass localised text.
class DsStateView extends StatelessWidget {
  const DsStateView({
    super.key,
    required this.title,
    this.icon,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : _loading = false;

  /// The loading state: a spinner with [title] under it.
  const DsStateView.loading({super.key, required this.title})
    : icon = null,
      message = null,
      actionLabel = null,
      onAction = null,
      _loading = true;

  final String title;
  final IconData? icon;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool _loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final action = actionLabel;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_loading)
              const CircularProgressIndicator()
            else if (icon != null)
              Icon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: DsSpacing.m),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: DsSpacing.s),
              Text(
                message!,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null && onAction != null) ...[
              const SizedBox(height: DsSpacing.l),
              FilledButton(onPressed: onAction, child: Text(action)),
            ],
          ],
        ),
      ),
    );
  }
}
