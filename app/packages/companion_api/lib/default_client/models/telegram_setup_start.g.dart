// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'telegram_setup_start.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TelegramSetupStart _$TelegramSetupStartFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['botName'],
    disallowNullValues: const ['botName'],
  );
  return TelegramSetupStart(botName: json['botName'] as String?);
}

Map<String, dynamic> _$TelegramSetupStartToJson(TelegramSetupStart instance) =>
    <String, dynamic>{'botName': ?instance.botName};
