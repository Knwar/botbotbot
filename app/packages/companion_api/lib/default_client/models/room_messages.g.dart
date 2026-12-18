// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_messages.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RoomMessages _$RoomMessagesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['messages', 'thinking', 'latestSeq'],
    disallowNullValues: const ['messages', 'thinking', 'latestSeq'],
  );
  return RoomMessages(
    messages: (json['messages'] as List<dynamic>)
        .map((e) => RoomMessage.fromJson(e as Map<String, dynamic>))
        .toList(),
    thinking: (json['thinking'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    latestSeq: RoomMessages._read_latestSeq(json['latestSeq']),
    additionalProperties:
        RoomMessages._extras(json, 'additionalProperties') == null
        ? const {}
        : RoomMessages._readExtras(
            RoomMessages._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RoomMessagesToJson(RoomMessages instance) =>
    <String, dynamic>{
      'messages': instance.messages.map((e) => e.toJson()).toList(),
      'thinking': instance.thinking,
      'latestSeq': ?RoomMessages._write_latestSeq(instance.latestSeq),
    };
