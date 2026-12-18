// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_running.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActivityRunning _$ActivityRunningFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'botId',
      'taskId',
      'name',
      'startedAt',
      'sessionId',
      'step',
      'steps',
    ],
    disallowNullValues: const ['botId', 'taskId', 'name'],
  );
  return ActivityRunning(
    botId: json['botId'] as String,
    taskId: json['taskId'] as String,
    name: json['name'] as String,
    startedAt: ActivityRunning._read_startedAt(json['startedAt']),
    sessionId: json['sessionId'] as String?,
    step: ActivityRunning._read_step(json['step']),
    steps: ActivityRunning._read_steps(json['steps']),
    additionalProperties:
        ActivityRunning._extras(json, 'additionalProperties') == null
        ? const {}
        : ActivityRunning._readExtras(
            ActivityRunning._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ActivityRunningToJson(ActivityRunning instance) =>
    <String, dynamic>{
      'botId': instance.botId,
      'taskId': instance.taskId,
      'name': instance.name,
      'startedAt': ActivityRunning._write_startedAt(instance.startedAt),
      'sessionId': instance.sessionId,
      'step': ActivityRunning._write_step(instance.step),
      'steps': ActivityRunning._write_steps(instance.steps),
    };
