// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_stop.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskStop _$TaskStopFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['stopped'],
    disallowNullValues: const ['stopped'],
  );
  return TaskStop(
    stopped: json['stopped'] as bool,
    additionalProperties: TaskStop._extras(json, 'additionalProperties') == null
        ? const {}
        : TaskStop._readExtras(TaskStop._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$TaskStopToJson(TaskStop instance) => <String, dynamic>{
  'stopped': instance.stopped,
};
