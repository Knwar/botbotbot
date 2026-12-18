// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_field_condition.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryFieldCondition _$MemoryFieldConditionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['key', 'value'],
    disallowNullValues: const ['key', 'value'],
  );
  return MemoryFieldCondition(
    key: json['key'] as String,
    value: json['value'] as String,
    additionalProperties:
        MemoryFieldCondition._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryFieldCondition._readExtras(
            MemoryFieldCondition._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryFieldConditionToJson(
  MemoryFieldCondition instance,
) => <String, dynamic>{'key': instance.key, 'value': instance.value};
