// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'telegram_setup_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TelegramSetupStatus _$TelegramSetupStatusFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['status', 'botUsername', 'ownerUserId', 'expiresAt'],
    disallowNullValues: const ['status'],
  );
  return TelegramSetupStatus(
    status: TelegramSetupStatus._read_status(json['status']),
    botUsername: json['botUsername'] as String?,
    ownerUserId: json['ownerUserId'] as String?,
    expiresAt: json['expiresAt'] as String?,
    additionalProperties:
        TelegramSetupStatus._extras(json, 'additionalProperties') == null
        ? const {}
        : TelegramSetupStatus._readExtras(
            TelegramSetupStatus._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$TelegramSetupStatusToJson(
  TelegramSetupStatus instance,
) => <String, dynamic>{
  'status': ?TelegramSetupStatus._write_status(instance.status),
  'botUsername': instance.botUsername,
  'ownerUserId': instance.ownerUserId,
  'expiresAt': instance.expiresAt,
};
