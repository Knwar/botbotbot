// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Room _$RoomFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'bots',
      'createdAt',
      'updatedAt',
      'latestSeq',
      'lastText',
      'lastAuthor',
      'lastAt',
    ],
    disallowNullValues: const ['id', 'name', 'bots', 'latestSeq'],
  );
  return Room(
    id: json['id'] as String,
    name: json['name'] as String,
    bots: (json['bots'] as List<dynamic>).map((e) => e as String).toList(),
    createdAt: Room._read_createdAt(json['createdAt']),
    updatedAt: Room._read_updatedAt(json['updatedAt']),
    latestSeq: Room._read_latestSeq(json['latestSeq']),
    lastText: json['lastText'] as String?,
    lastAuthor: json['lastAuthor'] as String?,
    lastAt: Room._read_lastAt(json['lastAt']),
    additionalProperties: Room._extras(json, 'additionalProperties') == null
        ? const {}
        : Room._readExtras(Room._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$RoomToJson(Room instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'bots': instance.bots,
  'createdAt': Room._write_createdAt(instance.createdAt),
  'updatedAt': Room._write_updatedAt(instance.updatedAt),
  'latestSeq': ?Room._write_latestSeq(instance.latestSeq),
  'lastText': instance.lastText,
  'lastAuthor': instance.lastAuthor,
  'lastAt': Room._write_lastAt(instance.lastAt),
};
