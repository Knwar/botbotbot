// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'whats_app_setup.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WhatsAppSetup _$WhatsAppSetupFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'setupId',
      'status',
      'qrPayload',
      'expiresAt',
      'mode',
      'accountName',
      'accountPhone',
      'error',
    ],
    disallowNullValues: const ['setupId', 'status'],
  );
  return WhatsAppSetup(
    setupId: json['setupId'] as String,
    status: json['status'] as String,
    qrPayload: json['qrPayload'] as String?,
    expiresAt: json['expiresAt'] as String?,
    mode: json['mode'] as String?,
    accountName: json['accountName'] as String?,
    accountPhone: json['accountPhone'] as String?,
    error: json['error'] as String?,
    additionalProperties:
        WhatsAppSetup._extras(json, 'additionalProperties') == null
        ? const {}
        : WhatsAppSetup._readExtras(
            WhatsAppSetup._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WhatsAppSetupToJson(WhatsAppSetup instance) =>
    <String, dynamic>{
      'setupId': instance.setupId,
      'status': instance.status,
      'qrPayload': instance.qrPayload,
      'expiresAt': instance.expiresAt,
      'mode': instance.mode,
      'accountName': instance.accountName,
      'accountPhone': instance.accountPhone,
      'error': instance.error,
    };
