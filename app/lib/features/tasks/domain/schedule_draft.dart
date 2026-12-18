import 'package:companion_api/companion_api.dart' as api;

/// Whether a task runs once or keeps repeating.
enum TaskWhen { once, repeating }

/// The friendly ways to repeat, each compiling to a Hermes schedule.
enum RepeatPreset { hours, daily, weekdays, weekly, custom }

/// A one-off run: at a chosen time, or a while from now.
enum OnceMode { at, inMinutes }

/// The schedule as the NewTask form edits it. [compile] turns it into the
/// string Hermes parses ("every 2h", "0 8 * * *", "30m", an ISO time), and
/// [ScheduleDraft.fromSchedule] reads a saved task back into the form.
class ScheduleDraft {
  const ScheduleDraft({
    this.when = TaskWhen.repeating,
    this.preset = RepeatPreset.daily,
    this.everyHours = 2,
    this.hour = 8,
    this.minute = 0,
    this.weekday = DateTime.monday,
    this.custom = '',
    this.onceMode = OnceMode.inMinutes,
    this.inMinutes = 30,
    this.at,
  });

  final TaskWhen when;
  final RepeatPreset preset;

  /// For [RepeatPreset.hours]: 1 to 23.
  final int everyHours;

  /// The time of day for daily, weekdays and weekly (cron time, which is
  /// the task's time zone).
  final int hour;
  final int minute;

  /// For [RepeatPreset.weekly]: [DateTime.monday] to [DateTime.sunday].
  final int weekday;

  /// For [RepeatPreset.custom]: anything Hermes accepts, usually cron.
  final String custom;

  final OnceMode onceMode;
  final int inMinutes;

  /// For [OnceMode.at], in the phone's time.
  final DateTime? at;

  ScheduleDraft copyWith({
    TaskWhen? when,
    RepeatPreset? preset,
    int? everyHours,
    int? hour,
    int? minute,
    int? weekday,
    String? custom,
    OnceMode? onceMode,
    int? inMinutes,
    DateTime? at,
  }) => ScheduleDraft(
    when: when ?? this.when,
    preset: preset ?? this.preset,
    everyHours: everyHours ?? this.everyHours,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    weekday: weekday ?? this.weekday,
    custom: custom ?? this.custom,
    onceMode: onceMode ?? this.onceMode,
    inMinutes: inMinutes ?? this.inMinutes,
    at: at ?? this.at,
  );

  static final _daily = RegExp(r'^(\d{1,2}) (\d{1,2}) \* \* \*$');
  static final _weekdays = RegExp(r'^(\d{1,2}) (\d{1,2}) \* \* 1-5$');
  static final _weekly = RegExp(r'^(\d{1,2}) (\d{1,2}) \* \* ([0-7])$');

  /// Reads a saved schedule; whatever has no preset becomes custom.
  factory ScheduleDraft.fromSchedule(api.TaskSchedule s) {
    switch (s.kind) {
      case api.TaskScheduleKind.once:
        return ScheduleDraft(
          when: TaskWhen.once,
          onceMode: OnceMode.at,
          at: s.runAt?.toLocal(),
        );
      case api.TaskScheduleKind.interval:
        final m = s.minutes?.round();
        if (m != null && m % 60 == 0 && m ~/ 60 >= 1 && m ~/ 60 <= 23) {
          return ScheduleDraft(preset: RepeatPreset.hours, everyHours: m ~/ 60);
        }
        return ScheduleDraft(
          preset: RepeatPreset.custom,
          custom: m == null ? s.display : 'every ${m}m',
        );
      case api.TaskScheduleKind.cron:
        final expr = (s.expr ?? s.display).trim().replaceAll(
          RegExp(r'\s+'),
          ' ',
        );
        ScheduleDraft? timed(RegExpMatch? m, RepeatPreset preset) {
          if (m == null) return null;
          final minute = int.parse(m.group(1)!);
          final hour = int.parse(m.group(2)!);
          if (minute > 59 || hour > 23) return null;
          final dow = m.groupCount >= 3 ? int.parse(m.group(3)!) : 1;
          return ScheduleDraft(
            preset: preset,
            hour: hour,
            minute: minute,
            weekday: dow == 0 ? DateTime.sunday : dow,
          );
        }

        return timed(_daily.firstMatch(expr), RepeatPreset.daily) ??
            timed(_weekdays.firstMatch(expr), RepeatPreset.weekdays) ??
            timed(_weekly.firstMatch(expr), RepeatPreset.weekly) ??
            ScheduleDraft(preset: RepeatPreset.custom, custom: expr);
    }
  }

  /// The Hermes schedule string, or null while the form is incomplete.
  String? compile() {
    if (when == TaskWhen.once) {
      return switch (onceMode) {
        OnceMode.inMinutes => '${inMinutes}m',
        OnceMode.at => at == null ? null : isoWithOffset(at!),
      };
    }
    return switch (preset) {
      RepeatPreset.hours => 'every ${everyHours}h',
      RepeatPreset.daily => '$minute $hour * * *',
      RepeatPreset.weekdays => '$minute $hour * * 1-5',
      RepeatPreset.weekly => '$minute $hour * * ${weekday % 7}',
      RepeatPreset.custom => custom.trim().isEmpty ? null : custom.trim(),
    };
  }

  /// The next run of a daily, weekdays or weekly schedule after [now], in
  /// the phone's time (the hint under the time). Null for the others.
  DateTime? nextRun(DateTime now) {
    if (when != TaskWhen.repeating) return null;
    final bool Function(DateTime) ok;
    switch (preset) {
      case RepeatPreset.daily:
        ok = (_) => true;
      case RepeatPreset.weekdays:
        ok = (d) => d.weekday <= DateTime.friday;
      case RepeatPreset.weekly:
        ok = (d) => d.weekday == weekday;
      case RepeatPreset.hours || RepeatPreset.custom:
        return null;
    }
    for (var i = 0; i < 8; i++) {
      final d = DateTime(now.year, now.month, now.day + i, hour, minute);
      if (d.isAfter(now) && ok(d)) return d;
    }
    return null;
  }
}

/// [t] as an ISO 8601 time with its UTC offset (`2026-12-19T08:00:00+01:00`),
/// so Hermes runs it at the moment the user picked whatever its own zone.
String isoWithOffset(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  final o = t.timeZoneOffset;
  final sign = o.isNegative ? '-' : '+';
  final abs = o.abs();
  return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}'
      'T${two(t.hour)}:${two(t.minute)}:00'
      '$sign${two(abs.inHours)}:${two(abs.inMinutes % 60)}';
}
