// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UsageModel _$UsageModelFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'model',
      'provider',
      'botIds',
      'inputTokens',
      'outputTokens',
      'costUsd',
      'actualCostUsd',
      'chats',
      'modelCalls',
      'priced',
    ],
    disallowNullValues: const [
      'model',
      'provider',
      'botIds',
      'inputTokens',
      'outputTokens',
      'costUsd',
      'actualCostUsd',
      'chats',
      'modelCalls',
      'priced',
    ],
  );
  return UsageModel(
    model: json['model'] as String,
    provider: json['provider'] as String,
    botIds: (json['botIds'] as List<dynamic>).map((e) => e as String).toList(),
    inputTokens: UsageModel._read_inputTokens(json['inputTokens']),
    outputTokens: UsageModel._read_outputTokens(json['outputTokens']),
    costUsd: json['costUsd'] as num,
    actualCostUsd: json['actualCostUsd'] as num,
    chats: UsageModel._read_chats(json['chats']),
    modelCalls: UsageModel._read_modelCalls(json['modelCalls']),
    priced: json['priced'] as bool,
    additionalProperties:
        UsageModel._extras(json, 'additionalProperties') == null
        ? const {}
        : UsageModel._readExtras(
            UsageModel._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UsageModelToJson(UsageModel instance) =>
    <String, dynamic>{
      'model': instance.model,
      'provider': instance.provider,
      'botIds': instance.botIds,
      'inputTokens': ?UsageModel._write_inputTokens(instance.inputTokens),
      'outputTokens': ?UsageModel._write_outputTokens(instance.outputTokens),
      'costUsd': instance.costUsd,
      'actualCostUsd': instance.actualCostUsd,
      'chats': ?UsageModel._write_chats(instance.chats),
      'modelCalls': ?UsageModel._write_modelCalls(instance.modelCalls),
      'priced': instance.priced,
    };
