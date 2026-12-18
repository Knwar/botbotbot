// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotUpdate _$BotUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['displayName', 'role', 'color', 'avatar', 'hidden'],
    disallowNullValues: const ['displayName', 'color', 'hidden'],
  );
  return BotUpdate(
    displayName: json['displayName'] as String?,
    role: json['role'] as String?,
    color: json['color'] as String?,
    avatar: json['avatar'] as String?,
    hidden: json['hidden'] as bool?,
  );
}

Map<String, dynamic> _$BotUpdateToJson(BotUpdate instance) => <String, dynamic>{
  'displayName': ?instance.displayName,
  'role': ?instance.role,
  'color': ?instance.color,
  'avatar': ?instance.avatar,
  'hidden': ?instance.hidden,
};
