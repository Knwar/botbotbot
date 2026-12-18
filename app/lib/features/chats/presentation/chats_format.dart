import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart'
    show OfflineError, RejectedError;
import '../../../l10n/gen/app_localizations.dart';

/// When something last happened, as a chat list shows it: "now", a time
/// today, "Yesterday", a weekday this week, else a date.
String chatTimeLabel(BuildContext context, DateTime at, {DateTime? now}) {
  final l10n = AppLocalizations.of(context);
  final local = at.toLocal();
  final current = now ?? DateTime.now();
  if (current.difference(local).inMinutes.abs() < 1) return l10n.chatsTimeNow;
  final days = DateUtils.dateOnly(current)
      .difference(DateUtils.dateOnly(local))
      .inDays;
  if (days <= 0) {
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(local));
  }
  if (days == 1) return l10n.chatsTimeYesterday;
  final locale = Localizations.localeOf(context).toString();
  return days < 7
      ? DateFormat.E(locale).format(local)
      : DateFormat.MMMd(locale).format(local);
}

/// Markdown made plain enough for a one-line preview.
String plainPreview(String md) => md
    .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
    .replaceAll(RegExp(r'[*_`#>]+'), '')
    .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m.group(1) ?? '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// What to tell the user when a change was refused: the server's own words
/// (a refusal's `detail`), "you're offline", or [fallback]. Never the raw
/// exception.
String failureText(BuildContext context, Object error, String fallback) {
  final l10n = AppLocalizations.of(context);
  return switch (error) {
    RejectedError(:final detail?) => detail,
    OfflineError() => l10n.stateOfflineTitle,
    _ => fallback,
  };
}
