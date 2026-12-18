// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_create.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskCreate _$TaskCreateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'name',
      'prompt',
      'schedule',
      'timezone',
      'reportTo',
      'notify',
      'model',
      'modelProvider',
      'runNow',
    ],
    requiredKeys: const ['name', 'prompt', 'schedule'],
    disallowNullValues: const [
      'name',
      'prompt',
      'schedule',
      'reportTo',
      'notify',
      'runNow',
    ],
  );
  return TaskCreate(
    name: json['name'] as String,
    prompt: json['prompt'] as String,
    schedule: json['schedule'] as String,
    timezone: json['timezone'] as String?,
    reportTo: TaskCreate._read_reportTo(json['reportTo']),
    notify: TaskCreate._read_notify(json['notify']),
    model: json['model'] as String?,
    modelProvider: json['modelProvider'] as String?,
    runNow: json['runNow'] as bool?,
  );
}

Map<String, dynamic> _$TaskCreateToJson(TaskCreate instance) =>
    <String, dynamic>{
      'name': instance.name,
      'prompt': instance.prompt,
      'schedule': instance.schedule,
      'timezone': ?instance.timezone,
      'reportTo': ?TaskCreate._write_reportTo(instance.reportTo),
      'notify': ?TaskCreate._write_notify(instance.notify),
      'model': ?instance.model,
      'modelProvider': ?instance.modelProvider,
      'runNow': ?instance.runNow,
    };
