// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'companion_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CompanionRunEvent _$CompanionRunEventFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'kind', 'botId', 'runId', 'at'],
    disallowNullValues: const ['seq', 'kind', 'at', 'reason'],
  );
  return CompanionRunEvent(
    seq: CompanionRunEvent._read_seq(json['seq']),
    kind: CompanionRunEvent._read_kind(json['kind']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionRunEvent._read_at(json['at']),
    reason: json['reason'] as String?,
    additionalProperties:
        CompanionRunEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionRunEvent._readExtras(
            CompanionRunEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionRunEventToJson(CompanionRunEvent instance) =>
    <String, dynamic>{
      'seq': ?CompanionRunEvent._write_seq(instance.seq),
      'kind': ?CompanionRunEvent._write_kind(instance.kind),
      'botId': instance.botId,
      'runId': instance.runId,
      'at': ?CompanionRunEvent._write_at(instance.at),
      'reason': ?instance.reason,
    };

CompanionInboxEvent _$CompanionInboxEventFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'kind', 'botId', 'runId', 'at', 'itemId'],
    disallowNullValues: const ['seq', 'kind', 'at', 'itemId', 'status'],
  );
  return CompanionInboxEvent(
    seq: CompanionInboxEvent._read_seq(json['seq']),
    kind: CompanionInboxEvent._read_kind(json['kind']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionInboxEvent._read_at(json['at']),
    itemId: json['itemId'] as String,
    status: json['status'] as String?,
    additionalProperties:
        CompanionInboxEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionInboxEvent._readExtras(
            CompanionInboxEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionInboxEventToJson(
  CompanionInboxEvent instance,
) => <String, dynamic>{
  'seq': ?CompanionInboxEvent._write_seq(instance.seq),
  'kind': ?CompanionInboxEvent._write_kind(instance.kind),
  'botId': instance.botId,
  'runId': instance.runId,
  'at': ?CompanionInboxEvent._write_at(instance.at),
  'itemId': instance.itemId,
  'status': ?instance.status,
};

CompanionMessageEvent _$CompanionMessageEventFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'botId', 'runId', 'at', 'messageId'],
    disallowNullValues: const ['seq', 'at', 'messageId'],
  );
  return CompanionMessageEvent(
    seq: CompanionMessageEvent._read_seq(json['seq']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionMessageEvent._read_at(json['at']),
    messageId: CompanionMessageEvent._read_messageId(json['messageId']),
    additionalProperties:
        CompanionMessageEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionMessageEvent._readExtras(
            CompanionMessageEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionMessageEventToJson(
  CompanionMessageEvent instance,
) => <String, dynamic>{
  'seq': ?CompanionMessageEvent._write_seq(instance.seq),
  'botId': instance.botId,
  'runId': instance.runId,
  'at': ?CompanionMessageEvent._write_at(instance.at),
  'messageId': ?CompanionMessageEvent._write_messageId(instance.messageId),
};

CompanionDeviceEvent _$CompanionDeviceEventFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'botId', 'runId', 'at', 'deviceId'],
    disallowNullValues: const ['seq', 'at', 'deviceId'],
  );
  return CompanionDeviceEvent(
    seq: CompanionDeviceEvent._read_seq(json['seq']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionDeviceEvent._read_at(json['at']),
    deviceId: json['deviceId'] as String,
    additionalProperties:
        CompanionDeviceEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionDeviceEvent._readExtras(
            CompanionDeviceEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionDeviceEventToJson(
  CompanionDeviceEvent instance,
) => <String, dynamic>{
  'seq': ?CompanionDeviceEvent._write_seq(instance.seq),
  'botId': instance.botId,
  'runId': instance.runId,
  'at': ?CompanionDeviceEvent._write_at(instance.at),
  'deviceId': instance.deviceId,
};
