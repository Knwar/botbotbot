import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/companion_gateway.dart';
import '../../../l10n/gen/app_localizations.dart';

String _time(BuildContext context, DateTime t) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(t.toLocal()));

/// How often a routine runs, in words: "Weekdays · 7:30 AM".
///
/// The hour in a cron schedule is in Hermes's own time zone, so the time
/// shown is the next run's, in the phone's time; the cron hour is the
/// fallback when Hermes gave no next run.
String routineScheduleLabel(BuildContext context, RoutineDto r) {
  final l10n = AppLocalizations.of(context);
  final s = r.schedule;
  final next = r.nextRunAt;
  final time = next != null
      ? _time(context, next)
      : s.hour != null
      ? MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay(hour: s.hour!, minute: s.minute ?? 0))
      : '';
  final locale = Localizations.localeOf(context).toString();
  // 2024-01-01 was a Monday: ISO weekday d is 2024-01-0d.
  String days(List<int> ds) => ds
      .map((d) => DateFormat.E(locale).format(DateTime(2024, 1, d)))
      .join(', ');
  return switch (s.cadence) {
    RoutineCadence.daily => l10n.routineDaily(time),
    RoutineCadence.weekdays => l10n.routineWeekdays(time),
    RoutineCadence.weekends => l10n.routineWeekends(time),
    RoutineCadence.weekly => l10n.routineWeekly(days(s.weekdays), time),
    RoutineCadence.monthly => l10n.routineMonthly(s.dayOfMonth ?? 1, time),
    RoutineCadence.hourly => l10n.routineHourly,
    RoutineCadence.everyMinutes => l10n.routineEveryMinutes(s.every ?? 1),
    RoutineCadence.everyHours => l10n.routineEveryHours(s.every ?? 1),
    RoutineCadence.everyDays => l10n.routineEveryDays(s.every ?? 1),
    RoutineCadence.other => s.raw,
  };
}

/// A next-run time: "Today 8:00 AM", "Tomorrow 7:30 AM", "Thu 9:00 AM".
String routineWhen(BuildContext context, DateTime at, {DateTime? now}) {
  final l10n = AppLocalizations.of(context);
  final local = at.toLocal();
  final today = DateUtils.dateOnly(now ?? DateTime.now());
  final day = DateUtils.dateOnly(local);
  final time = _time(context, local);
  final diff = day.difference(today).inDays;
  if (diff == 0) return l10n.routineToday(time);
  if (diff == 1) return l10n.routineTomorrow(time);
  final locale = Localizations.localeOf(context).toString();
  final date = diff < 7
      ? DateFormat.E(locale).format(local)
      : DateFormat.MMMd(locale).format(local);
  return '$date $time';
}
