// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skill.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Skill _$SkillFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'description',
      'category',
      'provenance',
      'enabledFor',
      'installedFor',
    ],
    disallowNullValues: const [
      'name',
      'description',
      'enabledFor',
      'installedFor',
    ],
  );
  return Skill(
    name: json['name'] as String,
    description: json['description'] as String,
    category: json['category'] as String?,
    provenance: json['provenance'] as String?,
    enabledFor: (json['enabledFor'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    installedFor: (json['installedFor'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties: Skill._extras(json, 'additionalProperties') == null
        ? const {}
        : Skill._readExtras(Skill._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$SkillToJson(Skill instance) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'category': instance.category,
  'provenance': instance.provenance,
  'enabledFor': instance.enabledFor,
  'installedFor': instance.installedFor,
};
