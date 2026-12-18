// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_field_option.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryFieldOption _$MemoryFieldOptionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['value', 'label'],
    disallowNullValues: const ['value', 'label'],
  );
  return MemoryFieldOption(
    value: json['value'] as String,
    label: json['label'] as String,
    additionalProperties:
        MemoryFieldOption._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryFieldOption._readExtras(
            MemoryFieldOption._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryFieldOptionToJson(MemoryFieldOption instance) =>
    <String, dynamic>{'value': instance.value, 'label': instance.label};
