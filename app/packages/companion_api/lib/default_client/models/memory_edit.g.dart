// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_edit.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryEdit _$MemoryEditFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['id', 'content'],
    requiredKeys: const ['id', 'content'],
    disallowNullValues: const ['id', 'content'],
  );
  return MemoryEdit(
    id: json['id'] as String,
    content: json['content'] as String,
  );
}

Map<String, dynamic> _$MemoryEditToJson(MemoryEdit instance) =>
    <String, dynamic>{'id': instance.id, 'content': instance.content};
