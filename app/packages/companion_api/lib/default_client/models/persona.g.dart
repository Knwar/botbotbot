// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'persona.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Persona _$PersonaFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['content'],
    requiredKeys: const ['content'],
    disallowNullValues: const ['content'],
  );
  return Persona(content: json['content'] as String);
}

Map<String, dynamic> _$PersonaToJson(Persona instance) => <String, dynamic>{
  'content': instance.content,
};
