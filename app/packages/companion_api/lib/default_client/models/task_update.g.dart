// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskUpdate _$TaskUpdateFromJson(Map<String, dynamic> json) {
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
      'enabled',
      'chatSessionId',
    ],
    disallowNullValues: const [
      'name',
      'prompt',
      'schedule',
      'reportTo',
      'notify',
      'enabled',
    ],
  );
  return TaskUpdate(
    name: json['name'] as String?,
    prompt: json['prompt'] as String?,
    schedule: json['schedule'] as String?,
    timezone: json['timezone'] as String?,
    reportTo: TaskUpdate._read_reportTo(json['reportTo']),
    notify: TaskUpdate._read_notify(json['notify']),
    model: json['model'] as String?,
    modelProvider: json['modelProvider'] as String?,
    enabled: json['enabled'] as bool?,
    chatSessionId: json['chatSessionId'] as String?,
  );
}

Map<String, dynamic> _$TaskUpdateToJson(TaskUpdate instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'prompt': ?instance.prompt,
      'schedule': ?instance.schedule,
      'timezone': ?instance.timezone,
      'reportTo': ?TaskUpdate._write_reportTo(instance.reportTo),
      'notify': ?TaskUpdate._write_notify(instance.notify),
      'model': ?instance.model,
      'modelProvider': ?instance.modelProvider,
      'enabled': ?instance.enabled,
      'chatSessionId': ?instance.chatSessionId,
    };
