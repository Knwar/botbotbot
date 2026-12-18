// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_recent.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActivityRecent _$ActivityRecentFromJson(Map<String, dynamic> json) {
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
      'name',
    ],
    disallowNullValues: const [
      'sessionId',
      'taskId',
      'botId',
      'status',
      'startedAt',
      'name',
    ],
  );
  return ActivityRecent(
    sessionId: json['sessionId'] as String,
    taskId: json['taskId'] as String,
    botId: json['botId'] as String,
    status: ActivityRecent._read_status(json['status']),
    startedAt: ActivityRecent._read_startedAt(json['startedAt']),
    endedAt: ActivityRecent._read_endedAt(json['endedAt']),
    durationSec: ActivityRecent._read_durationSec(json['durationSec']),
    summary: json['summary'] as String?,
    error: json['error'] as String?,
    name: json['name'] as String,
    additionalProperties:
        ActivityRecent._extras(json, 'additionalProperties') == null
        ? const {}
        : ActivityRecent._readExtras(
            ActivityRecent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ActivityRecentToJson(ActivityRecent instance) =>
    <String, dynamic>{
      'sessionId': instance.sessionId,
      'taskId': instance.taskId,
      'botId': instance.botId,
      'status': ?ActivityRecent._write_status(instance.status),
      'startedAt': ?ActivityRecent._write_startedAt(instance.startedAt),
      'endedAt': ActivityRecent._write_endedAt(instance.endedAt),
      'durationSec': ActivityRecent._write_durationSec(instance.durationSec),
      'summary': instance.summary,
      'error': instance.error,
      'name': instance.name,
    };
