// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'telegram_setup_apply.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TelegramSetupApply _$TelegramSetupApplyFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['allowedUserIds'],
    requiredKeys: const ['allowedUserIds'],
    disallowNullValues: const ['allowedUserIds'],
  );
  return TelegramSetupApply(
    allowedUserIds: (json['allowedUserIds'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
  );
}

Map<String, dynamic> _$TelegramSetupApplyToJson(TelegramSetupApply instance) =>
    <String, dynamic>{'allowedUserIds': instance.allowedUserIds};
