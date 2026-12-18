// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'setup_memory_provider_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetupMemoryProviderRequest _$SetupMemoryProviderRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['values'],
    disallowNullValues: const ['values'],
  );
  return SetupMemoryProviderRequest(
    values: (json['values'] as Map<String, dynamic>?)?.map(
      (k, e) => MapEntry(k, e as String),
    ),
  );
}

Map<String, dynamic> _$SetupMemoryProviderRequestToJson(
  SetupMemoryProviderRequest instance,
) => <String, dynamic>{'values': ?instance.values};
