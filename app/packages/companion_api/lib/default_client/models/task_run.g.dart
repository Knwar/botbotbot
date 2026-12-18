// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_run.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskRun _$TaskRunFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'sessionId',
      'taskId',
      'botId',
      'status',
      'startedAt',
      'endedAt',
      'durationSec',
      'summary',
      'error',
    ],
    disallowNullValues: const [
      'sessionId',
      'taskId',
      'botId',
      'status',
      'startedAt',
    ],
  );
  return TaskRun(
    sessionId: json['sessionId'] as String,
    taskId: json['taskId'] as String,
    botId: json['botId'] as String,
    status: TaskRun._read_status(json['status']),
    startedAt: TaskRun._read_startedAt(json['startedAt']),
    endedAt: TaskRun._read_endedAt(json['endedAt']),
    durationSec: TaskRun._read_durationSec(json['durationSec']),
    summary: json['summary'] as String?,
    error: json['error'] as String?,
    additionalProperties: TaskRun._extras(json, 'additionalProperties') == null
        ? const {}
        : TaskRun._readExtras(TaskRun._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$TaskRunToJson(TaskRun instance) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'taskId': instance.taskId,
  'botId': instance.botId,
  'status': ?TaskRun._write_status(instance.status),
  'startedAt': ?TaskRun._write_startedAt(instance.startedAt),
  'endedAt': TaskRun._write_endedAt(instance.endedAt),
  'durationSec': TaskRun._write_durationSec(instance.durationSec),
  'summary': instance.summary,
  'error': instance.error,
};
