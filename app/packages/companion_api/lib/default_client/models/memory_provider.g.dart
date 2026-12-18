// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_provider.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProvider _$MemoryProviderFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'description',
      'status',
      'configured',
      'dependenciesInstalled',
      'hasSetupSteps',
      'requiredEnv',
    ],
    disallowNullValues: const [
      'name',
      'description',
      'status',
      'configured',
      'dependenciesInstalled',
      'hasSetupSteps',
      'requiredEnv',
    ],
  );
  return MemoryProvider(
    name: json['name'] as String,
    description: json['description'] as String,
    status: MemoryProvider._read_status(json['status']),
    configured: json['configured'] as bool,
    dependenciesInstalled: json['dependenciesInstalled'] as bool,
    hasSetupSteps: json['hasSetupSteps'] as bool,
    requiredEnv: (json['requiredEnv'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        MemoryProvider._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryProvider._readExtras(
            MemoryProvider._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryProviderToJson(MemoryProvider instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
      'status': ?MemoryProvider._write_status(instance.status),
      'configured': instance.configured,
      'dependenciesInstalled': instance.dependenciesInstalled,
      'hasSetupSteps': instance.hasSetupSteps,
      'requiredEnv': instance.requiredEnv,
    };
