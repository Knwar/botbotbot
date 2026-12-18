// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Bot _$BotFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'role',
      'hidden',
      'id',
      'displayName',
      'color',
      'avatar',
      'profile',
    ],
    disallowNullValues: const [
      'hidden',
      'id',
      'displayName',
      'color',
      'profile',
      'appearance',
    ],
  );
  return Bot(
    role: json['role'] as String?,
    hidden: json['hidden'] as bool,
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    color: json['color'] as String,
    avatar: json['avatar'] as String?,
    profile: json['profile'] as String,
    appearance: json['appearance'] == null
        ? null
        : BotAppearance.fromJson(json['appearance'] as Map<String, dynamic>),
    additionalProperties: Bot._extras(json, 'additionalProperties') == null
        ? const {}
        : Bot._readExtras(Bot._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$BotToJson(Bot instance) => <String, dynamic>{
  'role': instance.role,
  'hidden': instance.hidden,
  'id': instance.id,
  'displayName': instance.displayName,
  'color': instance.color,
  'avatar': instance.avatar,
  'profile': instance.profile,
  'appearance': ?instance.appearance?.toJson(),
};
