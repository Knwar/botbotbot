// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hub_skill.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HubSkill _$HubSkillFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'description',
      'identifier',
      'source',
      'trustLevel',
      'tags',
    ],
    disallowNullValues: const ['name', 'description', 'identifier', 'tags'],
  );
  return HubSkill(
    name: json['name'] as String,
    description: json['description'] as String,
    identifier: json['identifier'] as String,
    source: json['source'] as String?,
    trustLevel: json['trustLevel'] as String?,
    tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties: HubSkill._extras(json, 'additionalProperties') == null
        ? const {}
        : HubSkill._readExtras(HubSkill._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$HubSkillToJson(HubSkill instance) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'identifier': instance.identifier,
  'source': instance.source,
  'trustLevel': instance.trustLevel,
  'tags': instance.tags,
};
