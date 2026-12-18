import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';

/// A row of the control screens (Machines, Models, Capabilities): a title,
/// a coloured status line under it and an action at the end, a hairline
/// below.
class ControlRow extends StatelessWidget {
  const ControlRow({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.monoTitle = false,
    this.trailing,
    this.onTap,
    this.divider = true,
  });

  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final bool monoTitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          border: divider ? Border(bottom: BorderSide(color: p.divider)) : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: monoTitle
                        ? DsTheme.mono(
                            context,
                            size: 14,
                            weight: FontWeight.w500,
                          )
                        : const TextStyle(fontSize: 15),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 13,
                        color: subtitleColor ?? p.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

/// The small outlined pill button of the rows (Restart, Run, Sign in).
class ControlPillButton extends StatelessWidget {
  const ControlPillButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(44, 36),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}

/// Asks before something that cannot be taken back. True when confirmed.
Future<bool> confirmControlAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.controlCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}

/// A failed change, said in a snackbar: the server's own words when it gave
/// some, otherwise offline or a generic line.
void showControlError(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);
  final text = switch (error) {
    OfflineError() => l10n.stateOfflineTitle,
    _ when isManagementNotSetUp(error) => l10n.stateManagementOffTitle,
    RejectedError(:final detail?) => detail,
    _ => l10n.controlChangeFailed,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

/// A short confirmation in a snackbar.
void showControlDone(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
