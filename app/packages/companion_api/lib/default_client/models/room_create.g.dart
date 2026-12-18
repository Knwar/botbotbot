// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_create.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RoomCreate _$RoomCreateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['name', 'bots'],
    requiredKeys: const ['name', 'bots'],
    disallowNullValues: const ['name', 'bots'],
  );
  return RoomCreate(
    name: json['name'] as String,
    bots: (json['bots'] as List<dynamic>).map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$RoomCreateToJson(RoomCreate instance) =>
    <String, dynamic>{'name': instance.name, 'bots': instance.bots};
