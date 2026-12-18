// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_model_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotModelInfo _$BotModelInfoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['provider', 'model', 'followsDefault'],
    disallowNullValues: const ['provider', 'model', 'followsDefault'],
  );
  return BotModelInfo(
    provider: json['provider'] as String,
    model: json['model'] as String,
    followsDefault: json['followsDefault'] as bool,
    additionalProperties:
        BotModelInfo._extras(json, 'additionalProperties') == null
        ? const {}
        : BotModelInfo._readExtras(
            BotModelInfo._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$BotModelInfoToJson(BotModelInfo instance) =>
    <String, dynamic>{
      'provider': instance.provider,
      'model': instance.model,
      'followsDefault': instance.followsDefault,
    };
