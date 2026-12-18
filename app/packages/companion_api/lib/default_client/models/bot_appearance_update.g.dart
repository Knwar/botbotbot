// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_appearance_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotAppearanceUpdate _$BotAppearanceUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['avatar', 'background'],
    disallowNullValues: const ['avatar', 'background'],
  );
  return BotAppearanceUpdate(
    avatar: json['avatar'] == null
        ? null
        : BotAvatar.fromJson(json['avatar'] as Map<String, dynamic>),
    background: json['background'] == null
        ? null
        : ChatBackground.fromJson(json['background'] as Map<String, dynamic>),
  );
}

Map<String, dynamic> _$BotAppearanceUpdateToJson(
  BotAppearanceUpdate instance,
) => <String, dynamic>{
  'avatar': ?instance.avatar?.toJson(),
  'background': ?instance.background?.toJson(),
};
