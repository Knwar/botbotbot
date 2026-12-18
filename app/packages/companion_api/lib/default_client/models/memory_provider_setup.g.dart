// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_provider_setup.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProviderSetup _$MemoryProviderSetupFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['ok', 'status', 'steps'],
    disallowNullValues: const ['ok', 'steps'],
  );
  return MemoryProviderSetup(
    ok: json['ok'] as bool,
    status: json['status'] as String?,
    steps: (json['steps'] as List<dynamic>)
        .map(
          (e) =>
              MemoryProviderSetupStepsItem.fromJson(e as Map<String, dynamic>),
        )
        .toList(),
    additionalProperties:
        MemoryProviderSetup._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryProviderSetup._readExtras(
            MemoryProviderSetup._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryProviderSetupToJson(
  MemoryProviderSetup instance,
) => <String, dynamic>{
  'ok': instance.ok,
  'status': instance.status,
  'steps': instance.steps.map((e) => e.toJson()).toList(),
};
