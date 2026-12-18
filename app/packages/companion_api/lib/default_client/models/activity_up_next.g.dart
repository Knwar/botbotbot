// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_up_next.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActivityUpNext _$ActivityUpNextFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['botId', 'taskId', 'name', 'at'],
    disallowNullValues: const ['botId', 'taskId', 'name'],
  );
  return ActivityUpNext(
    botId: json['botId'] as String,
    taskId: json['taskId'] as String,
    name: json['name'] as String,
    at: ActivityUpNext._read_at(json['at']),
    additionalProperties:
        ActivityUpNext._extras(json, 'additionalProperties') == null
        ? const {}
        : ActivityUpNext._readExtras(
            ActivityUpNext._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ActivityUpNextToJson(ActivityUpNext instance) =>
    <String, dynamic>{
      'botId': instance.botId,
      'taskId': instance.taskId,
      'name': instance.name,
      'at': ActivityUpNext._write_at(instance.at),
    };
