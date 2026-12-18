// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_direction.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VoiceDirection _$VoiceDirectionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['available', 'reason'],
    requiredKeys: const ['available', 'reason'],
    disallowNullValues: const ['available'],
  );
  return VoiceDirection(
    available: json['available'] as bool,
    reason: json['reason'] as String?,
  );
}

Map<String, dynamic> _$VoiceDirectionToJson(VoiceDirection instance) =>
    <String, dynamic>{
      'available': instance.available,
      'reason': instance.reason,
    };
