// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolset_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolsetSummary _$ToolsetSummaryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'label',
      'description',
      'enabled',
      'configured',
      'hasProviders',
    ],
    disallowNullValues: const [
      'name',
      'label',
      'description',
      'enabled',
      'configured',
      'hasProviders',
    ],
  );
  return ToolsetSummary(
    name: json['name'] as String,
    label: json['label'] as String,
    description: json['description'] as String,
    enabled: json['enabled'] as bool,
    configured: json['configured'] as bool,
    hasProviders: json['hasProviders'] as bool,
    additionalProperties:
        ToolsetSummary._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolsetSummary._readExtras(
            ToolsetSummary._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolsetSummaryToJson(ToolsetSummary instance) =>
    <String, dynamic>{
      'name': instance.name,
      'label': instance.label,
      'description': instance.description,
      'enabled': instance.enabled,
      'configured': instance.configured,
      'hasProviders': instance.hasProviders,
    };
