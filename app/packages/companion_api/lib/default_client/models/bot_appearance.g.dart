// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_appearance.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotAppearance _$BotAppearanceFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['avatar', 'background', 'chats'],
    requiredKeys: const ['avatar', 'background', 'chats'],
    disallowNullValues: const ['avatar', 'background', 'chats'],
  );
  return BotAppearance(
    avatar: BotAvatar.fromJson(json['avatar'] as Map<String, dynamic>),
    background: ChatBackground.fromJson(
      json['background'] as Map<String, dynamic>,
    ),
    chats: (json['chats'] as List<dynamic>)
        .map((e) => ChatBackgroundOverride.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

Map<String, dynamic> _$BotAppearanceToJson(BotAppearance instance) =>
    <String, dynamic>{
      'avatar': instance.avatar.toJson(),
      'background': instance.background.toJson(),
      'chats': instance.chats.map((e) => e.toJson()).toList(),
    };
