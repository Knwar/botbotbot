// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolset_keys.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolsetKeys _$ToolsetKeysFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['set'],
    disallowNullValues: const ['set'],
  );
  return ToolsetKeys(
    set2: Map<String, bool>.from(json['set'] as Map),
    additionalProperties:
        ToolsetKeys._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolsetKeys._readExtras(
            ToolsetKeys._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolsetKeysToJson(ToolsetKeys instance) =>
    <String, dynamic>{'set': instance.set2};
