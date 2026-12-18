// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_choice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelChoice _$ModelChoiceFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['provider', 'model'],
    requiredKeys: const ['provider', 'model'],
    disallowNullValues: const ['provider', 'model'],
  );
  return ModelChoice(
    provider: json['provider'] as String,
    model: json['model'] as String,
  );
}

Map<String, dynamic> _$ModelChoiceToJson(ModelChoice instance) =>
    <String, dynamic>{'provider': instance.provider, 'model': instance.model};
