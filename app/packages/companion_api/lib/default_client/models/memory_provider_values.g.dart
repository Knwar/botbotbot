// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_provider_values.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProviderValues _$MemoryProviderValuesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['values'],
    requiredKeys: const ['values'],
    disallowNullValues: const ['values'],
  );
  return MemoryProviderValues(
    values: Map<String, String>.from(json['values'] as Map),
  );
}

Map<String, dynamic> _$MemoryProviderValuesToJson(
  MemoryProviderValues instance,
) => <String, dynamic>{'values': instance.values};
