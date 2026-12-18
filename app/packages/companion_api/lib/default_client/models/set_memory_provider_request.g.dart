// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_memory_provider_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetMemoryProviderRequest _$SetMemoryProviderRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['provider'],
    requiredKeys: const ['provider'],
    disallowNullValues: const ['provider'],
  );
  return SetMemoryProviderRequest(provider: json['provider'] as String);
}

Map<String, dynamic> _$SetMemoryProviderRequestToJson(
  SetMemoryProviderRequest instance,
) => <String, dynamic>{'provider': instance.provider};
