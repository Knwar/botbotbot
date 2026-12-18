// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scheduled_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ScheduledModel _$ScheduledModelFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['mode', 'provider', 'model'],
    requiredKeys: const ['mode'],
    disallowNullValues: const ['mode'],
  );
  return ScheduledModel(
    mode: ScheduledModel._read_mode(json['mode']),
    provider: json['provider'] as String?,
    model: json['model'] as String?,
  );
}

Map<String, dynamic> _$ScheduledModelToJson(ScheduledModel instance) =>
    <String, dynamic>{
      'mode': ?ScheduledModel._write_mode(instance.mode),
      'provider': ?instance.provider,
      'model': ?instance.model,
    };
