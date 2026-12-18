// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'whats_app_setup_start.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WhatsAppSetupStart _$WhatsAppSetupStartFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['mode', 'allowedUsers', 'reset'],
    disallowNullValues: const ['mode', 'allowedUsers', 'reset'],
  );
  return WhatsAppSetupStart(
    mode: WhatsAppSetupStart._read_mode(json['mode']),
    allowedUsers: json['allowedUsers'] as String?,
    reset: json['reset'] as bool?,
  );
}

Map<String, dynamic> _$WhatsAppSetupStartToJson(WhatsAppSetupStart instance) =>
    <String, dynamic>{
      'mode': ?WhatsAppSetupStart._write_mode(instance.mode),
      'allowedUsers': ?instance.allowedUsers,
      'reset': ?instance.reset,
    };
