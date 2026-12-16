// Routines: Hermes's scheduled jobs (`GET .../hermes/api/jobs`), as the app
// shows them. Hermes 1.0.3 answers `{jobs: [job]}` for the list and `{job}`
// for pause and resume; a job carries `id`, `name`, `schedule`
// (`{kind: cron, expr, display}` or `{kind: interval, minutes, display}`),
// `schedule_display`, `enabled`, `state` (`scheduled` | `paused` |
// `completed` | …), `next_run_at`, `last_run_at`, `last_status` (`ok` |
// `error` | null), `last_error`, `paused_reason` and `repeat`.

/// What a schedule means, so the UI can say it in the phone's language.
enum RoutineCadence {
  /// Every day at [RoutineSchedule.hour]:[RoutineSchedule.minute].
  daily,

  /// Monday to Friday at a time.
  weekdays,

  /// Saturday and Sunday at a time.
  weekends,

  /// On [RoutineSchedule.weekdays] at a time.
  weekly,

  /// On day [RoutineSchedule.dayOfMonth] of every month at a time.
  monthly,

  /// Every hour, at [RoutineSchedule.minute] past.
  hourly,

  /// Every [RoutineSchedule.every] minutes.
  everyMinutes,

  /// Every [RoutineSchedule.every] hours.
  everyHours,

  /// Every [RoutineSchedule.every] days.
  everyDays,

  /// Anything else: show [RoutineSchedule.raw].
  other,
}

/// A parsed schedule. Times are as Hermes evaluates the cron expression (its
/// own time zone, often UTC in the container): for "when next", prefer
/// [RoutineDto.nextRunAt], which is an absolute instant.
class RoutineSchedule {
  const RoutineSchedule({
    required this.cadence,
    required this.raw,
    this.hour,
    this.minute,
    this.weekdays = const [],
    this.dayOfMonth,
    this.every,
  });

  final RoutineCadence cadence;

  /// Hermes's own display string (`0 8 * * *`, `every 1m`).
  final String raw;
  final int? hour;
  final int? minute;

  /// ISO weekdays, 1 = Monday … 7 = Sunday, for [RoutineCadence.weekly].
  final List<int> weekdays;
  final int? dayOfMonth;

  /// The interval count for the `every…` cadences.
  final int? every;

  /// An English label, for logs and tests. The UI should format from the
  /// fields with its own localized strings.
  String get englishLabel {
    String hm() =>
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return switch (cadence) {
      RoutineCadence.daily => 'Every day · ${hm()}',
      RoutineCadence.weekdays => 'Weekdays · ${hm()}',
      RoutineCadence.weekends => 'Weekends · ${hm()}',
      RoutineCadence.weekly =>
        '${weekdays.map((d) => names[d - 1]).join(', ')} · ${hm()}',
      RoutineCadence.monthly => 'Monthly on day $dayOfMonth · ${hm()}',
      RoutineCadence.hourly =>
        'Every hour at :${minute.toString().padLeft(2, '0')}',
      RoutineCadence.everyMinutes =>
        every == 1 ? 'Every minute' : 'Every $every minutes',
      RoutineCadence.everyHours =>
        every == 1 ? 'Every hour' : 'Every $every hours',
      RoutineCadence.everyDays =>
        every == 1 ? 'Every day' : 'Every $every days',
      RoutineCadence.other => raw,
    };
  }

  /// From a job's `schedule` object (and `schedule_display` as fallback).
  static RoutineSchedule fromJson(Object? schedule, {String? display}) {
    final s = schedule is Map ? schedule : const <String, Object?>{};
    final raw = _str(s['display']) ?? display ?? _str(s['expr']) ?? '';
    final other = RoutineSchedule(cadence: RoutineCadence.other, raw: raw);
    switch (s['kind']) {
      case 'interval':
        final m = s['minutes'];
        if (m is! int || m <= 0) return other;
        if (m % 1440 == 0) {
          return RoutineSchedule(
            cadence: RoutineCadence.everyDays,
            raw: raw,
            every: m ~/ 1440,
          );
        }
        if (m % 60 == 0) {
          return RoutineSchedule(
            cadence: RoutineCadence.everyHours,
            raw: raw,
            every: m ~/ 60,
          );
        }
        return RoutineSchedule(
          cadence: RoutineCadence.everyMinutes,
          raw: raw,
          every: m,
        );
      case 'cron':
        return parseCron(_str(s['expr']) ?? raw) ?? other;
      default:
        return other;
    }
  }

  /// The common shapes of a 5-field cron expression; null for anything else.
  static RoutineSchedule? parseCron(String expr) {
    final f = expr.trim().split(RegExp(r'\s+'));
    if (f.length != 5) return null;
    final [min, hour, dom, mon, dow] = f;
    if (mon != '*') return null;
    final m = _int(min, 0, 59);
    final h = _int(hour, 0, 23);

    // Intervals: */N minutes, M */N hours.
    final stepMin = RegExp(r'^\*/(\d+)$').firstMatch(min);
    if (stepMin != null && hour == '*' && dom == '*' && dow == '*') {
      return RoutineSchedule(
        cadence: RoutineCadence.everyMinutes,
        raw: expr,
        every: int.parse(stepMin[1]!),
      );
    }
    final stepHour = RegExp(r'^\*/(\d+)$').firstMatch(hour);
    if (m != null && stepHour != null && dom == '*' && dow == '*') {
      return RoutineSchedule(
        cadence: RoutineCadence.everyHours,
        raw: expr,
        minute: m,
        every: int.parse(stepHour[1]!),
      );
    }
    if (m != null && hour == '*' && dom == '*' && dow == '*') {
      return RoutineSchedule(
        cadence: RoutineCadence.hourly,
        raw: expr,
        minute: m,
      );
    }
    if (m == null || h == null) return null;

    if (dom == '*' && dow == '*') {
      return RoutineSchedule(
        cadence: RoutineCadence.daily,
        raw: expr,
        hour: h,
        minute: m,
      );
    }
    if (dow == '*') {
      final d = _int(dom, 1, 31);
      if (d == null) return null;
      return RoutineSchedule(
        cadence: RoutineCadence.monthly,
        raw: expr,
        hour: h,
        minute: m,
        dayOfMonth: d,
      );
    }
    if (dom != '*') return null;
    final days = _weekdays(dow);
    if (days == null || days.isEmpty) return null;
    final cadence = switch (days) {
      [1, 2, 3, 4, 5] => RoutineCadence.weekdays,
      [6, 7] => RoutineCadence.weekends,
      [1, 2, 3, 4, 5, 6, 7] => RoutineCadence.daily,
      _ => RoutineCadence.weekly,
    };
    return RoutineSchedule(
      cadence: cadence,
      raw: expr,
      hour: h,
      minute: m,
      weekdays: cadence == RoutineCadence.weekly ? days : const [],
    );
  }

  static const _dayNames = {
    'sun': 7, 'mon': 1, 'tue': 2, 'wed': 3, 'thu': 4, 'fri': 5, 'sat': 6, //
  };

  /// Cron day-of-week (0 or 7 = Sunday, names, lists, ranges) as sorted ISO
  /// weekdays; null when it is not one of those.
  static List<int>? _weekdays(String field) {
    int? one(String t) {
      final n = int.tryParse(t);
      if (n != null) return n >= 0 && n <= 7 ? (n == 0 ? 7 : n) : null;
      return _dayNames[t.toLowerCase()];
    }

    final out = <int>{};
    for (final part in field.split(',')) {
      final range = part.split('-');
      if (range.length == 2) {
        final a = int.tryParse(range[0]) ?? _dayNames[range[0].toLowerCase()];
        final b = int.tryParse(range[1]) ?? _dayNames[range[1].toLowerCase()];
        if (a == null || b == null || a < 0 || b > 7 || a > b) return null;
        for (var d = a; d <= b; d++) {
          out.add(d == 0 ? 7 : d);
        }
      } else {
        final d = one(part);
        if (d == null) return null;
        out.add(d);
      }
    }
    return out.toList()..sort();
  }

  static int? _int(String v, int lo, int hi) {
    final n = int.tryParse(v);
    return n != null && n >= lo && n <= hi ? n : null;
  }
}

/// One scheduled job.
class RoutineDto {
  const RoutineDto({
    required this.id,
    required this.name,
    required this.schedule,
    required this.state,
    required this.enabled,
    this.nextRunAt,
    this.lastRunAt,
    this.lastStatus,
    this.lastError,
    this.pausedReason,
  });

  final String id;
  final String name;
  final RoutineSchedule schedule;

  /// Hermes's `state`: `scheduled`, `paused`, `completed`, or another it adds.
  final String state;
  final bool enabled;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;

  /// `ok`, `error`, or null before its first run.
  final String? lastStatus;
  final String? lastError;
  final String? pausedReason;

  bool get isPaused => state == 'paused';

  /// A one-shot that has run: it cannot be resumed (Hermes answers 500).
  bool get isFinished => state == 'completed';

  /// Whether the pause/resume switch applies.
  bool get canToggle => !isFinished;

  bool get lastRunFailed => lastStatus == 'error';

  /// A job object; null when it has no id.
  static RoutineDto? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = _str(json['id']);
    if (id == null) return null;
    final state = _str(json['state']) ?? 'scheduled';
    return RoutineDto(
      id: id,
      name: _str(json['name']) ?? _str(json['prompt']) ?? id,
      schedule: RoutineSchedule.fromJson(
        json['schedule'],
        display: _str(json['schedule_display']),
      ),
      state: state,
      enabled: json['enabled'] is bool
          ? json['enabled']! as bool
          : state == 'scheduled',
      nextRunAt: _time(json['next_run_at']),
      lastRunAt: _time(json['last_run_at']),
      lastStatus: _str(json['last_status']),
      lastError: _str(json['last_error']),
      pausedReason: _str(json['paused_reason']),
    );
  }

  /// `{jobs: [...]}` (or a bare list); jobs without an id are skipped.
  static List<RoutineDto> listFromJson(Object? body) {
    final raw = body is Map ? body['jobs'] : body;
    if (raw is! List) return const [];
    return [for (final j in raw) ?fromJson(j)];
  }

  /// `{job: {...}}` from pause or resume.
  static RoutineDto? fromJobResponse(Object? body) =>
      fromJson(body is Map && body.containsKey('job') ? body['job'] : body);
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

DateTime? _time(Object? v) => v is String ? DateTime.tryParse(v) : null;
