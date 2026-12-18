import 'package:companion_api/companion_api.dart' as api;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../domain/schedule_draft.dart';

/// A clock time in the user's 12/24-hour preference ("8:00 AM", "08:00").
String taskTime(BuildContext context, int hour, int minute) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: hour, minute: minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// The time of [t] in the phone's zone.
String taskClock(BuildContext context, DateTime t) {
  final l = t.toLocal();
  return taskTime(context, l.hour, l.minute);
}

/// A weekday's short name (Mon) for [weekday] 1 (Monday) to 7.
String taskWeekday(BuildContext context, int weekday) {
  final locale = Localizations.localeOf(context).toString();
  // 2024-01-01 was a Monday.
  return DateFormat.E(locale).format(DateTime(2024, 1, weekday));
}

/// A day relative to [now]: Today, Yesterday, Tomorrow, a weekday within a
/// week, else the date.
String taskDay(BuildContext context, DateTime t, {DateTime? now}) {
  final l10n = AppLocalizations.of(context);
  final local = t.toLocal();
  final today = DateUtils.dateOnly(now ?? DateTime.now());
  final diff = DateUtils.dateOnly(local).difference(today).inDays;
  if (diff == 0) return l10n.tasksToday;
  if (diff == -1) return l10n.tasksYesterday;
  if (diff == 1) return l10n.tasksTomorrow;
  final locale = Localizations.localeOf(context).toString();
  return diff.abs() < 7
      ? DateFormat.EEEE(locale).format(local)
      : DateFormat.MMMd(locale).format(local);
}

/// A moment near now, short: "Today 18:00", "Sat 8:00", "Dec 2 7:30".
String taskWhen(BuildContext context, DateTime t, {DateTime? now}) {
  final l10n = AppLocalizations.of(context);
  final local = t.toLocal();
  final today = DateUtils.dateOnly(now ?? DateTime.now());
  final diff = DateUtils.dateOnly(local).difference(today).inDays;
  final locale = Localizations.localeOf(context).toString();
  final day = switch (diff) {
    0 => l10n.tasksToday,
    -1 => l10n.tasksYesterday,
    1 => l10n.tasksTomorrow,
    _ when diff.abs() < 7 => DateFormat.E(locale).format(local),
    _ => DateFormat.MMMd(locale).format(local),
  };
  return l10n.tasksDayTime(day, taskClock(context, local));
}

/// "Next run tomorrow" (or, [withTime], "Next run tomorrow at 8:00 AM").
String taskNextRun(BuildContext context, DateTime t, {bool withTime = false}) {
  final l10n = AppLocalizations.of(context);
  final local = t.toLocal();
  final today = DateUtils.dateOnly(DateTime.now());
  final diff = DateUtils.dateOnly(local).difference(today).inDays;
  final locale = Localizations.localeOf(context).toString();
  final day = diff < 7
      ? DateFormat.EEEE(locale).format(local)
      : DateFormat.MMMd(locale).format(local);
  if (!withTime) {
    return switch (diff) {
      0 => l10n.tasksNextRunToday,
      1 => l10n.tasksNextRunTomorrow,
      _ => l10n.tasksNextRunOn(day),
    };
  }
  final time = taskClock(context, local);
  return switch (diff) {
    0 => l10n.tasksNextRunTodayAt(time),
    1 => l10n.tasksNextRunTomorrowAt(time),
    _ => l10n.tasksNextRunOnAt(day, time),
  };
}

/// A run's length: "41 s", "3 min", "1 h 5 min".
String taskDuration(BuildContext context, Duration d) {
  final l10n = AppLocalizations.of(context);
  final s = d.inSeconds;
  if (s < 60) return l10n.tasksDurationSeconds(s);
  if (s < 3600) return l10n.tasksDurationMinutes(d.inMinutes);
  return l10n.tasksDurationHours(d.inHours, d.inMinutes % 60);
}

/// How often a task runs, in words ("every day at 8:00 AM"); Hermes's own
/// wording when it has no friendly form.
String taskScheduleLabel(BuildContext context, api.TaskSchedule s) {
  final l10n = AppLocalizations.of(context);
  final d = ScheduleDraft.fromSchedule(s);
  if (d.when == TaskWhen.once) {
    return d.at == null
        ? s.display
        : l10n.tasksScheduleOnce(taskWhen(context, d.at!));
  }
  final time = taskTime(context, d.hour, d.minute);
  return switch (d.preset) {
    RepeatPreset.hours => l10n.tasksScheduleHours(d.everyHours),
    RepeatPreset.daily => l10n.tasksScheduleDaily(time),
    RepeatPreset.weekdays => l10n.tasksScheduleWeekdays(time),
    RepeatPreset.weekly => l10n.tasksScheduleWeekly(
      DateFormat.EEEE(Localizations.localeOf(context).toString())
          .format(DateTime(2024, 1, d.weekday)),
      time,
    ),
    RepeatPreset.custom => s.display,
  };
}
