// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Usage _$UsageFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'days',
      'totals',
      'daily',
      'bots',
      'models',
      'unpricedTokens',
    ],
    disallowNullValues: const [
      'days',
      'totals',
      'daily',
      'bots',
      'models',
      'unpricedTokens',
    ],
  );
  return Usage(
    days: Usage._read_days(json['days']),
    totals: UsageTotals.fromJson(json['totals'] as Map<String, dynamic>),
    daily: (json['daily'] as List<dynamic>)
        .map((e) => UsageDay.fromJson(e as Map<String, dynamic>))
        .toList(),
    bots: (json['bots'] as List<dynamic>)
        .map((e) => UsageBot.fromJson(e as Map<String, dynamic>))
        .toList(),
    models: (json['models'] as List<dynamic>)
        .map((e) => UsageModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    unpricedTokens: Usage._read_unpricedTokens(json['unpricedTokens']),
    additionalProperties: Usage._extras(json, 'additionalProperties') == null
        ? const {}
        : Usage._readExtras(Usage._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$UsageToJson(Usage instance) => <String, dynamic>{
  'days': ?Usage._write_days(instance.days),
  'totals': instance.totals.toJson(),
  'daily': instance.daily.map((e) => e.toJson()).toList(),
  'bots': instance.bots.map((e) => e.toJson()).toList(),
  'models': instance.models.map((e) => e.toJson()).toList(),
  'unpricedTokens': ?Usage._write_unpricedTokens(instance.unpricedTokens),
};
