// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_schedule.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskSchedule _$TaskScheduleFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['kind', 'display', 'expr', 'minutes', 'runAt'],
    disallowNullValues: const ['kind', 'display'],
  );
  return TaskSchedule(
    kind: TaskSchedule._read_kind(json['kind']),
    display: json['display'] as String,
    expr: json['expr'] as String?,
    minutes: json['minutes'] as num?,
    runAt: TaskSchedule._read_runAt(json['runAt']),
    additionalProperties:
        TaskSchedule._extras(json, 'additionalProperties') == null
        ? const {}
        : TaskSchedule._readExtras(
            TaskSchedule._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TaskScheduleToJson(TaskSchedule instance) =>
    <String, dynamic>{
      'kind': ?TaskSchedule._write_kind(instance.kind),
      'display': instance.display,
      'expr': instance.expr,
      'minutes': instance.minutes,
      'runAt': TaskSchedule._write_runAt(instance.runAt),
    };
