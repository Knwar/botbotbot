// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Plugin _$PluginFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'description',
      'version',
      'source',
      'enabledFor',
      'needsAuth',
    ],
    disallowNullValues: const [
      'name',
      'description',
      'enabledFor',
      'needsAuth',
      'canRemove',
      'canUpdate',
    ],
  );
  return Plugin(
    name: json['name'] as String,
    description: json['description'] as String,
    version: json['version'] as String?,
    source: json['source'] as String?,
    enabledFor: (json['enabledFor'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    needsAuth: json['needsAuth'] as bool,
    canRemove: json['canRemove'] as bool?,
    canUpdate: json['canUpdate'] as bool?,
    additionalProperties: Plugin._extras(json, 'additionalProperties') == null
        ? const {}
        : Plugin._readExtras(Plugin._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$PluginToJson(Plugin instance) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'version': instance.version,
  'source': instance.source,
  'enabledFor': instance.enabledFor,
  'needsAuth': instance.needsAuth,
  'canRemove': ?instance.canRemove,
  'canUpdate': ?instance.canUpdate,
};
