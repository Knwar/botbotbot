// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolset_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolsetDetail _$ToolsetDetailFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'label',
      'description',
      'activeProvider',
      'providers',
      'searchBackend',
      'extractBackend',
    ],
    disallowNullValues: const [
      'name',
      'label',
      'description',
      'providers',
      'models',
    ],
  );
  return ToolsetDetail(
    name: json['name'] as String,
    label: json['label'] as String,
    description: json['description'] as String,
    activeProvider: json['activeProvider'] as String?,
    providers: (json['providers'] as List<dynamic>)
        .map((e) => ToolProvider.fromJson(e as Map<String, dynamic>))
        .toList(),
    searchBackend: json['searchBackend'] as String?,
    extractBackend: json['extractBackend'] as String?,
    models: json['models'] == null
        ? null
        : ToolModels.fromJson(json['models'] as Map<String, dynamic>),
    additionalProperties:
        ToolsetDetail._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolsetDetail._readExtras(
            ToolsetDetail._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolsetDetailToJson(ToolsetDetail instance) =>
    <String, dynamic>{
      'name': instance.name,
      'label': instance.label,
      'description': instance.description,
      'activeProvider': instance.activeProvider,
      'providers': instance.providers.map((e) => e.toJson()).toList(),
      'searchBackend': instance.searchBackend,
      'extractBackend': instance.extractBackend,
      'models': ?instance.models?.toJson(),
    };
