// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_avatar.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotAvatar _$BotAvatarFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['kind', 'seed', 'imageId'],
    requiredKeys: const ['kind', 'seed'],
    disallowNullValues: const ['kind', 'seed'],
  );
  return BotAvatar(
    kind: BotAvatar._read_kind(json['kind']),
    seed: json['seed'] as String,
    imageId: json['imageId'] as String?,
  );
}

Map<String, dynamic> _$BotAvatarToJson(BotAvatar instance) => <String, dynamic>{
  'kind': ?BotAvatar._write_kind(instance.kind),
  'seed': instance.seed,
  'imageId': ?instance.imageId,
};
