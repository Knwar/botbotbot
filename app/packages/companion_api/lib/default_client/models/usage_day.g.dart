// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_day.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UsageDay _$UsageDayFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'day',
      'inputTokens',
      'outputTokens',
      'costUsd',
      'chats',
      'modelCalls',
    ],
    disallowNullValues: const [
      'day',
      'inputTokens',
      'outputTokens',
      'costUsd',
      'chats',
      'modelCalls',
    ],
  );
  return UsageDay(
    day: json['day'] as String,
    inputTokens: UsageDay._read_inputTokens(json['inputTokens']),
    outputTokens: UsageDay._read_outputTokens(json['outputTokens']),
    costUsd: json['costUsd'] as num,
    chats: UsageDay._read_chats(json['chats']),
    modelCalls: UsageDay._read_modelCalls(json['modelCalls']),
    additionalProperties: UsageDay._extras(json, 'additionalProperties') == null
        ? const {}
        : UsageDay._readExtras(UsageDay._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$UsageDayToJson(UsageDay instance) => <String, dynamic>{
  'day': instance.day,
  'inputTokens': ?UsageDay._write_inputTokens(instance.inputTokens),
  'outputTokens': ?UsageDay._write_outputTokens(instance.outputTokens),
  'costUsd': instance.costUsd,
  'chats': ?UsageDay._write_chats(instance.chats),
  'modelCalls': ?UsageDay._write_modelCalls(instance.modelCalls),
};
