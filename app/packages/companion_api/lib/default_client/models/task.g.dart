// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Task _$TaskFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'botId',
      'name',
      'prompt',
      'schedule',
      'timezone',
      'enabled',
      'state',
      'nextRunAt',
      'lastRunAt',
      'lastStatus',
      'lastError',
      'model',
      'modelProvider',
      'reportTo',
      'notify',
      'chatSessionId',
      'runCount',
      'runningSince',
    ],
    disallowNullValues: const [
      'id',
      'botId',
      'name',
      'prompt',
      'schedule',
      'enabled',
      'state',
      'reportTo',
      'notify',
      'runCount',
    ],
  );
  return Task(
    id: json['id'] as String,
    botId: json['botId'] as String,
    name: json['name'] as String,
    prompt: json['prompt'] as String,
    schedule: TaskSchedule.fromJson(json['schedule'] as Map<String, dynamic>),
    timezone: json['timezone'] as String?,
    enabled: json['enabled'] as bool,
    state: json['state'] as String,
    nextRunAt: Task._read_nextRunAt(json['nextRunAt']),
    lastRunAt: Task._read_lastRunAt(json['lastRunAt']),
    lastStatus: json['lastStatus'] as String?,
    lastError: json['lastError'] as String?,
    model: json['model'] as String?,
    modelProvider: json['modelProvider'] as String?,
    reportTo: Task._read_reportTo(json['reportTo']),
    notify: Task._read_notify(json['notify']),
    chatSessionId: json['chatSessionId'] as String?,
    runCount: Task._read_runCount(json['runCount']),
    runningSince: Task._read_runningSince(json['runningSince']),
    additionalProperties: Task._extras(json, 'additionalProperties') == null
        ? const {}
        : Task._readExtras(Task._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$TaskToJson(Task instance) => <String, dynamic>{
  'id': instance.id,
  'botId': instance.botId,
  'name': instance.name,
  'prompt': instance.prompt,
  'schedule': instance.schedule.toJson(),
  'timezone': instance.timezone,
  'enabled': instance.enabled,
  'state': instance.state,
  'nextRunAt': Task._write_nextRunAt(instance.nextRunAt),
  'lastRunAt': Task._write_lastRunAt(instance.lastRunAt),
  'lastStatus': instance.lastStatus,
  'lastError': instance.lastError,
  'model': instance.model,
  'modelProvider': instance.modelProvider,
  'reportTo': ?Task._write_reportTo(instance.reportTo),
  'notify': ?Task._write_notify(instance.notify),
  'chatSessionId': instance.chatSessionId,
  'runCount': ?Task._write_runCount(instance.runCount),
  'runningSince': Task._write_runningSince(instance.runningSince),
};
