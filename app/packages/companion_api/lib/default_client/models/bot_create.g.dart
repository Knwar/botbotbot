// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_create.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotCreate _$BotCreateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'id',
      'displayName',
      'role',
      'description',
      'color',
      'avatar',
      'avatarSeed',
      'soul',
      'cloneFrom',
      'model',
      'modelProvider',
      'toolsets',
      'messageOtherBots',
    ],
    requiredKeys: const ['id', 'displayName'],
    disallowNullValues: const [
      'id',
      'displayName',
      'toolsets',
      'messageOtherBots',
    ],
  );
  return BotCreate(
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    role: json['role'] as String?,
    description: json['description'] as String?,
    color: json['color'] as String?,
    avatar: json['avatar'] as String?,
    avatarSeed: json['avatarSeed'] as String?,
    soul: json['soul'] as String?,
    cloneFrom: json['cloneFrom'] as String?,
    model: json['model'] as String?,
    modelProvider: json['modelProvider'] as String?,
    toolsets: BotCreate._read_toolsets(json['toolsets']),
    messageOtherBots: json['messageOtherBots'] as bool?,
  );
}

Map<String, dynamic> _$BotCreateToJson(BotCreate instance) => <String, dynamic>{
  'id': instance.id,
  'displayName': instance.displayName,
  'role': ?instance.role,
  'description': ?instance.description,
  'color': ?instance.color,
  'avatar': ?instance.avatar,
  'avatarSeed': ?instance.avatarSeed,
  'soul': ?instance.soul,
  'cloneFrom': ?instance.cloneFrom,
  'model': ?instance.model,
  'modelProvider': ?instance.modelProvider,
  'toolsets': ?BotCreate._write_toolsets(instance.toolsets),
  'messageOtherBots': ?instance.messageOtherBots,
};
