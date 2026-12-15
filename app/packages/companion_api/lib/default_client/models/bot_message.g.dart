// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotMessage _$BotMessageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['id', 'botId', 'text', 'createdAt'],
    requiredKeys: const ['id', 'botId', 'text', 'createdAt'],
    disallowNullValues: const ['id', 'botId', 'text', 'createdAt'],
  );
  return BotMessage(
    id: BotMessage._read_id(json['id']),
    botId: json['botId'] as String,
    text: json['text'] as String,
    createdAt: BotMessage._read_createdAt(json['createdAt']),
  );
}

Map<String, dynamic> _$BotMessageToJson(BotMessage instance) =>
    <String, dynamic>{
      'id': ?BotMessage._write_id(instance.id),
      'botId': instance.botId,
      'text': instance.text,
      'createdAt': ?BotMessage._write_createdAt(instance.createdAt),
    };
