// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fallback_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FallbackModel _$FallbackModelFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['provider', 'model'],
    requiredKeys: const ['provider', 'model'],
    disallowNullValues: const ['provider', 'model'],
  );
  return FallbackModel(
    provider: json['provider'] as String,
    model: json['model'] as String,
  );
}

Map<String, dynamic> _$FallbackModelToJson(FallbackModel instance) =>
    <String, dynamic>{'provider': instance.provider, 'model': instance.model};
