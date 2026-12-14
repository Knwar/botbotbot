// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Bot _$BotFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'displayName', 'color', 'avatar', 'profile'],
    disallowNullValues: const ['id', 'displayName', 'color', 'profile'],
  );
  return Bot(
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    color: json['color'] as String,
    avatar: json['avatar'] as String?,
    profile: json['profile'] as String,
    additionalProperties: Bot._extras(json, 'additionalProperties') == null
        ? const {}
        : Bot._readExtras(Bot._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$BotToJson(Bot instance) => <String, dynamic>{
  'id': instance.id,
  'displayName': instance.displayName,
  'color': instance.color,
  'avatar': instance.avatar,
  'profile': instance.profile,
};
