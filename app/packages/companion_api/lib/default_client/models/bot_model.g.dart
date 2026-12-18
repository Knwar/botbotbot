// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotModel _$BotModelFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['botId', 'provider', 'model'],
    disallowNullValues: const ['botId', 'provider', 'model'],
  );
  return BotModel(
    botId: json['botId'] as String,
    provider: json['provider'] as String,
    model: json['model'] as String,
    additionalProperties: BotModel._extras(json, 'additionalProperties') == null
        ? const {}
        : BotModel._readExtras(BotModel._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$BotModelToJson(BotModel instance) => <String, dynamic>{
  'botId': instance.botId,
  'provider': instance.provider,
  'model': instance.model,
};
