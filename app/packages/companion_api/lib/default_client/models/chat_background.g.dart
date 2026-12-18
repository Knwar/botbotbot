// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_background.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatBackground _$ChatBackgroundFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['kind', 'preset', 'imageId', 'dim', 'blur'],
    requiredKeys: const ['kind'],
    disallowNullValues: const ['kind', 'dim', 'blur'],
  );
  return ChatBackground(
    kind: ChatBackground._read_kind(json['kind']),
    preset: json['preset'] as String?,
    imageId: json['imageId'] as String?,
    dim: json['dim'] as num?,
    blur: json['blur'] as num?,
  );
}

Map<String, dynamic> _$ChatBackgroundToJson(ChatBackground instance) =>
    <String, dynamic>{
      'kind': ?ChatBackground._write_kind(instance.kind),
      'preset': ?instance.preset,
      'imageId': ?instance.imageId,
      'dim': ?instance.dim,
      'blur': ?instance.blur,
    };
