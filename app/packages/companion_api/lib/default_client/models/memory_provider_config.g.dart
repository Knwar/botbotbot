// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_provider_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProviderConfig _$MemoryProviderConfigFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'label', 'fields'],
    disallowNullValues: const ['name', 'label', 'fields'],
  );
  return MemoryProviderConfig(
    name: json['name'] as String,
    label: json['label'] as String,
    fields: (json['fields'] as List<dynamic>)
        .map((e) => MemoryField.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        MemoryProviderConfig._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryProviderConfig._readExtras(
            MemoryProviderConfig._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryProviderConfigToJson(
  MemoryProviderConfig instance,
) => <String, dynamic>{
  'name': instance.name,
  'label': instance.label,
  'fields': instance.fields.map((e) => e.toJson()).toList(),
};
