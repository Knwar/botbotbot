// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RoomMessage _$RoomMessageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['seq', 'author', 'text', 'at'],
    disallowNullValues: const ['seq', 'text'],
  );
  return RoomMessage(
    seq: RoomMessage._read_seq(json['seq']),
    author: json['author'] as String?,
    text: json['text'] as String,
    at: RoomMessage._read_at(json['at']),
    additionalProperties:
        RoomMessage._extras(json, 'additionalProperties') == null
        ? const {}
        : RoomMessage._readExtras(
            RoomMessage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RoomMessageToJson(RoomMessage instance) =>
    <String, dynamic>{
      'seq': ?RoomMessage._write_seq(instance.seq),
      'author': instance.author,
      'text': instance.text,
      'at': RoomMessage._write_at(instance.at),
    };
