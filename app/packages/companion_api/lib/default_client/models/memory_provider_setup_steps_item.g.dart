// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_provider_setup_steps_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryProviderSetupStepsItem _$MemoryProviderSetupStepsItemFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'kind', 'status', 'detail'],
    disallowNullValues: const ['name', 'kind', 'status'],
  );
  return MemoryProviderSetupStepsItem(
    name: json['name'] as String,
    kind: json['kind'] as String,
    status: json['status'] as String,
    detail: json['detail'] as String?,
    additionalProperties:
        MemoryProviderSetupStepsItem._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : MemoryProviderSetupStepsItem._readExtras(
            MemoryProviderSetupStepsItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryProviderSetupStepsItemToJson(
  MemoryProviderSetupStepsItem instance,
) => <String, dynamic>{
  'name': instance.name,
  'kind': instance.kind,
  'status': instance.status,
  'detail': instance.detail,
};
