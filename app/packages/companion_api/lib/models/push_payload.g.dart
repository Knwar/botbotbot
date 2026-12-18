// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_payload.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PushPayload _$PushPayloadFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'v',
      'msgId',
      'kind',
      'botId',
      'messageId',
      'taskId',
      'inboxItemId',
      'runId',
      'expiresAt',
      'preview',
      'actions',
    ],
    requiredKeys: const [
      'v',
      'msgId',
      'kind',
      'botId',
      'inboxItemId',
      'runId',
      'expiresAt',
      'preview',
    ],
    disallowNullValues: const [
      'v',
      'msgId',
      'kind',
      'botId',
      'messageId',
      'taskId',
      'preview',
      'actions',
    ],
  );
  return PushPayload(
    v: PushPayload._read_v(json['v']),
    msgId: json['msgId'] as String,
    kind: PushPayload._read_kind(json['kind']),
    botId: json['botId'] as String,
    messageId: PushPayload._read_messageId(json['messageId']),
    taskId: json['taskId'] as String?,
    inboxItemId: json['inboxItemId'] as String?,
    runId: json['runId'] as String?,
    expiresAt: PushPayload._read_expiresAt(json['expiresAt']),
    preview: PushPayload._read_preview(json['preview']),
    actions: (json['actions'] as List<dynamic>?)
        ?.map((e) => PushAction.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

Map<String, dynamic> _$PushPayloadToJson(PushPayload instance) =>
    <String, dynamic>{
      'v': ?PushPayload._write_v(instance.v),
      'msgId': instance.msgId,
      'kind': ?PushPayload._write_kind(instance.kind),
      'botId': instance.botId,
      'messageId': ?PushPayload._write_messageId(instance.messageId),
      'taskId': ?instance.taskId,
      'inboxItemId': instance.inboxItemId,
      'runId': instance.runId,
      'expiresAt': PushPayload._write_expiresAt(instance.expiresAt),
      'preview': ?PushPayload._write_preview(instance.preview),
      'actions': ?instance.actions?.map((e) => e.toJson()).toList(),
    };
