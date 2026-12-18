// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_provider_active.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProviderActive _$MemoryProviderActiveFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['active', 'restartRequired'],
    disallowNullValues: const ['active', 'restartRequired'],
  );
  return MemoryProviderActive(
    active: json['active'] as String,
    restartRequired: json['restartRequired'] as bool,
    additionalProperties:
        MemoryProviderActive._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryProviderActive._readExtras(
            MemoryProviderActive._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryProviderActiveToJson(
  MemoryProviderActive instance,
) => <String, dynamic>{
  'active': instance.active,
  'restartRequired': instance.restartRequired,
};
