// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'telegram_setup.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TelegramSetup _$TelegramSetupFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'setupId',
      'deepLink',
      'qrPayload',
      'suggestedUsername',
      'expiresAt',
    ],
    disallowNullValues: const ['setupId', 'deepLink', 'qrPayload'],
  );
  return TelegramSetup(
    setupId: json['setupId'] as String,
    deepLink: json['deepLink'] as String,
    qrPayload: json['qrPayload'] as String,
    suggestedUsername: json['suggestedUsername'] as String?,
    expiresAt: json['expiresAt'] as String?,
    additionalProperties:
        TelegramSetup._extras(json, 'additionalProperties') == null
        ? const {}
        : TelegramSetup._readExtras(
            TelegramSetup._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TelegramSetupToJson(TelegramSetup instance) =>
    <String, dynamic>{
      'setupId': instance.setupId,
      'deepLink': instance.deepLink,
      'qrPayload': instance.qrPayload,
      'suggestedUsername': instance.suggestedUsername,
      'expiresAt': instance.expiresAt,
    };
