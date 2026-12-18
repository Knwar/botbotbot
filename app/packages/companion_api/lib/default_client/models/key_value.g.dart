// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'key_value.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KeyValue _$KeyValueFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['value'],
    requiredKeys: const ['value'],
    disallowNullValues: const ['value'],
  );
  return KeyValue(value: json['value'] as String);
}

Map<String, dynamic> _$KeyValueToJson(KeyValue instance) => <String, dynamic>{
  'value': instance.value,
};
