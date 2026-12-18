// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolset_provider_set.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolsetProviderSet _$ToolsetProviderSetFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['provider', 'needsSubscription'],
    disallowNullValues: const ['provider', 'needsSubscription'],
  );
  return ToolsetProviderSet(
    provider: json['provider'] as String,
    needsSubscription: json['needsSubscription'] as bool,
    additionalProperties:
        ToolsetProviderSet._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolsetProviderSet._readExtras(
            ToolsetProviderSet._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolsetProviderSetToJson(ToolsetProviderSet instance) =>
    <String, dynamic>{
      'provider': instance.provider,
      'needsSubscription': instance.needsSubscription,
    };
