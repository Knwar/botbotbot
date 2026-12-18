// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_provider_key.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolProviderKey _$ToolProviderKeyFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['key', 'label', 'url', 'set'],
    disallowNullValues: const ['key', 'label', 'set'],
  );
  return ToolProviderKey(
    key: json['key'] as String,
    label: json['label'] as String,
    url: json['url'] as String?,
    set2: json['set'] as bool,
    additionalProperties:
        ToolProviderKey._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolProviderKey._readExtras(
            ToolProviderKey._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolProviderKeyToJson(ToolProviderKey instance) =>
    <String, dynamic>{
      'key': instance.key,
      'label': instance.label,
      'url': instance.url,
      'set': instance.set2,
    };
