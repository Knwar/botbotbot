// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Memory _$MemoryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'about', 'title', 'body', 'updatedAt'],
    disallowNullValues: const ['id', 'about', 'title', 'body'],
  );
  return Memory(
    id: json['id'] as String,
    about: Memory._read_about(json['about']),
    title: json['title'] as String,
    body: json['body'] as String,
    updatedAt: Memory._read_updatedAt(json['updatedAt']),
    additionalProperties: Memory._extras(json, 'additionalProperties') == null
        ? const {}
        : Memory._readExtras(Memory._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$MemoryToJson(Memory instance) => <String, dynamic>{
  'id': instance.id,
  'about': ?Memory._write_about(instance.about),
  'title': instance.title,
  'body': instance.body,
  'updatedAt': Memory._write_updatedAt(instance.updatedAt),
};
