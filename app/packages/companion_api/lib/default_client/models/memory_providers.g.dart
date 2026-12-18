// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_providers.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProviders _$MemoryProvidersFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['active', 'providers'],
    disallowNullValues: const ['active', 'providers'],
  );
  return MemoryProviders(
    active: json['active'] as String,
    providers: (json['providers'] as List<dynamic>)
        .map((e) => MemoryProvider.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        MemoryProviders._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryProviders._readExtras(
            MemoryProviders._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryProvidersToJson(MemoryProviders instance) =>
    <String, dynamic>{
      'active': instance.active,
      'providers': instance.providers.map((e) => e.toJson()).toList(),
    };
