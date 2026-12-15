// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inbox_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InboxItem _$InboxItemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'id',
      'botId',
      'runId',
      'sessionId',
      'kind',
      'promptId',
      'summary',
      'payload',
      'risk',
      'status',
      'answerable',
      'createdAt',
      'expiresAt',
      'resolvedAt',
      'resolvedByDevice',
      'resolution',
    ],
    requiredKeys: const [
      'id',
      'botId',
      'runId',
      'sessionId',
      'kind',
      'promptId',
      'summary',
      'payload',
      'risk',
      'status',
      'answerable',
      'createdAt',
      'expiresAt',
      'resolvedAt',
      'resolvedByDevice',
      'resolution',
    ],
    disallowNullValues: const [
      'id',
      'botId',
      'kind',
      'summary',
      'payload',
      'risk',
      'status',
      'answerable',
      'createdAt',
    ],
  );
  return InboxItem(
    id: json['id'] as String,
    botId: json['botId'] as String,
    runId: json['runId'] as String?,
    sessionId: json['sessionId'] as String?,
    kind: InboxItem._read_kind(json['kind']),
    promptId: json['promptId'] as String?,
    summary: json['summary'] as String,
    payload: json['payload'] as Map<String, dynamic>,
    risk: InboxItem._read_risk(json['risk']),
    status: InboxItem._read_status(json['status']),
    answerable: json['answerable'] as bool,
    createdAt: InboxItem._read_createdAt(json['createdAt']),
    expiresAt: InboxItem._read_expiresAt(json['expiresAt']),
    resolvedAt: InboxItem._read_resolvedAt(json['resolvedAt']),
    resolvedByDevice: json['resolvedByDevice'] as String?,
    resolution: json['resolution'] as Map<String, dynamic>?,
  );
}

Map<String, dynamic> _$InboxItemToJson(InboxItem instance) => <String, dynamic>{
  'id': instance.id,
  'botId': instance.botId,
  'runId': instance.runId,
  'sessionId': instance.sessionId,
  'kind': ?InboxItem._write_kind(instance.kind),
  'promptId': instance.promptId,
  'summary': instance.summary,
  'payload': instance.payload,
  'risk': ?InboxItem._write_risk(instance.risk),
  'status': ?InboxItem._write_status(instance.status),
  'answerable': instance.answerable,
  'createdAt': ?InboxItem._write_createdAt(instance.createdAt),
  'expiresAt': InboxItem._write_expiresAt(instance.expiresAt),
  'resolvedAt': InboxItem._write_resolvedAt(instance.resolvedAt),
  'resolvedByDevice': instance.resolvedByDevice,
  'resolution': instance.resolution,
};
