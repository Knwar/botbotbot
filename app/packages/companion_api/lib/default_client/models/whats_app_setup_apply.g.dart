// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'whats_app_setup_apply.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WhatsAppSetupApply _$WhatsAppSetupApplyFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['mode', 'allowedUsers'],
    disallowNullValues: const ['mode', 'allowedUsers'],
  );
  return WhatsAppSetupApply(
    mode: WhatsAppSetupApply._read_mode(json['mode']),
    allowedUsers: json['allowedUsers'] as String?,
  );
}

Map<String, dynamic> _$WhatsAppSetupApplyToJson(WhatsAppSetupApply instance) =>
    <String, dynamic>{
      'mode': ?WhatsAppSetupApply._write_mode(instance.mode),
      'allowedUsers': ?instance.allowedUsers,
    };
