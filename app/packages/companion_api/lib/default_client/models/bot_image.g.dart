// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_image.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotImage _$BotImageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['id', 'type', 'size'],
    requiredKeys: const ['id', 'type', 'size'],
    disallowNullValues: const ['id', 'type', 'size'],
  );
  return BotImage(
    id: json['id'] as String,
    type: BotImage._read_type(json['type']),
    size: BotImage._read_size(json['size']),
  );
}

Map<String, dynamic> _$BotImageToJson(BotImage instance) => <String, dynamic>{
  'id': instance.id,
  'type': ?BotImage._write_type(instance.type),
  'size': ?BotImage._write_size(instance.size),
};
