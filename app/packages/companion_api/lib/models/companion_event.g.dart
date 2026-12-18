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

CompanionTaskEvent _$CompanionTaskEventFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'botId', 'runId', 'at', 'taskId', 'status'],
    disallowNullValues: const ['seq', 'at', 'taskId', 'status', 'sessionId'],
  );
  return CompanionTaskEvent(
    seq: CompanionTaskEvent._read_seq(json['seq']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionTaskEvent._read_at(json['at']),
    taskId: json['taskId'] as String,
    status: CompanionTaskEvent._read_status(json['status']),
    sessionId: json['sessionId'] as String?,
    additionalProperties:
        CompanionTaskEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionTaskEvent._readExtras(
            CompanionTaskEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionTaskEventToJson(CompanionTaskEvent instance) =>
    <String, dynamic>{
      'seq': ?CompanionTaskEvent._write_seq(instance.seq),
      'botId': instance.botId,
      'runId': instance.runId,
      'at': ?CompanionTaskEvent._write_at(instance.at),
      'taskId': instance.taskId,
      'status': ?CompanionTaskEvent._write_status(instance.status),
      'sessionId': ?instance.sessionId,
    };

CompanionRoomEvent _$CompanionRoomEventFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'botId', 'runId', 'at', 'roomId'],
    disallowNullValues: const ['seq', 'at'],
  );
  return CompanionRoomEvent(
    seq: CompanionRoomEvent._read_seq(json['seq']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionRoomEvent._read_at(json['at']),
    roomId: json['roomId'] as String?,
    additionalProperties:
        CompanionRoomEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionRoomEvent._readExtras(
            CompanionRoomEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionRoomEventToJson(CompanionRoomEvent instance) =>
    <String, dynamic>{
      'seq': ?CompanionRoomEvent._write_seq(instance.seq),
      'botId': instance.botId,
      'runId': instance.runId,
      'at': ?CompanionRoomEvent._write_at(instance.at),
      'roomId': instance.roomId,
    };

CompanionAppearanceEvent _$CompanionAppearanceEventFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'botId', 'runId', 'at', 'sessionId'],
    disallowNullValues: const ['seq', 'at'],
  );
  return CompanionAppearanceEvent(
    seq: CompanionAppearanceEvent._read_seq(json['seq']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionAppearanceEvent._read_at(json['at']),
    sessionId: json['sessionId'] as String?,
    additionalProperties:
        CompanionAppearanceEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionAppearanceEvent._readExtras(
            CompanionAppearanceEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionAppearanceEventToJson(
  CompanionAppearanceEvent instance,
) => <String, dynamic>{
  'seq': ?CompanionAppearanceEvent._write_seq(instance.seq),
  'botId': instance.botId,
  'runId': instance.runId,
  'at': ?CompanionAppearanceEvent._write_at(instance.at),
  'sessionId': instance.sessionId,
};

CompanionPairingEvent _$CompanionPairingEventFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'botId', 'runId', 'at'],
    disallowNullValues: const ['seq', 'at'],
  );
  return CompanionPairingEvent(
    seq: CompanionPairingEvent._read_seq(json['seq']),
    botId: json['botId'] as String?,
    runId: json['runId'] as String?,
    at: CompanionPairingEvent._read_at(json['at']),
    additionalProperties:
        CompanionPairingEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : CompanionPairingEvent._readExtras(
            CompanionPairingEvent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CompanionPairingEventToJson(
  CompanionPairingEvent instance,
) => <String, dynamic>{
  'seq': ?CompanionPairingEvent._write_seq(instance.seq),
  'botId': instance.botId,
  'runId': instance.runId,
  'at': ?CompanionPairingEvent._write_at(instance.at),
};
