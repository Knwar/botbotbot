// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_totals.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UsageTotals _$UsageTotalsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'inputTokens',
      'outputTokens',
      'cacheReadTokens',
      'reasoningTokens',
      'costUsd',
      'actualCostUsd',
      'chats',
      'modelCalls',
    ],
    disallowNullValues: const [
      'inputTokens',
      'outputTokens',
      'cacheReadTokens',
      'reasoningTokens',
      'costUsd',
      'actualCostUsd',
      'chats',
      'modelCalls',
    ],
  );
  return UsageTotals(
    inputTokens: UsageTotals._read_inputTokens(json['inputTokens']),
    outputTokens: UsageTotals._read_outputTokens(json['outputTokens']),
    cacheReadTokens: UsageTotals._read_cacheReadTokens(json['cacheReadTokens']),
    reasoningTokens: UsageTotals._read_reasoningTokens(json['reasoningTokens']),
    costUsd: json['costUsd'] as num,
    actualCostUsd: json['actualCostUsd'] as num,
    chats: UsageTotals._read_chats(json['chats']),
    modelCalls: UsageTotals._read_modelCalls(json['modelCalls']),
    additionalProperties:
        UsageTotals._extras(json, 'additionalProperties') == null
        ? const {}
        : UsageTotals._readExtras(
            UsageTotals._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$UsageTotalsToJson(UsageTotals instance) =>
    <String, dynamic>{
      'inputTokens': ?UsageTotals._write_inputTokens(instance.inputTokens),
      'outputTokens': ?UsageTotals._write_outputTokens(instance.outputTokens),
      'cacheReadTokens': ?UsageTotals._write_cacheReadTokens(
        instance.cacheReadTokens,
      ),
      'reasoningTokens': ?UsageTotals._write_reasoningTokens(
        instance.reasoningTokens,
      ),
      'costUsd': instance.costUsd,
      'actualCostUsd': instance.actualCostUsd,
      'chats': ?UsageTotals._write_chats(instance.chats),
      'modelCalls': ?UsageTotals._write_modelCalls(instance.modelCalls),
    };
