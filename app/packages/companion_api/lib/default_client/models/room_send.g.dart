// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_send.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RoomSend _$RoomSendFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['text'],
    requiredKeys: const ['text'],
    disallowNullValues: const ['text'],
  );
  return RoomSend(text: json['text'] as String);
}

Map<String, dynamic> _$RoomSendToJson(RoomSend instance) => <String, dynamic>{
  'text': instance.text,
};
