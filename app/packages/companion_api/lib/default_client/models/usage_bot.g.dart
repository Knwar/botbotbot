// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usage_bot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UsageBot _$UsageBotFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['botId', 'available', 'totals'],
    disallowNullValues: const ['botId', 'available', 'totals'],
  );
  return UsageBot(
    botId: json['botId'] as String,
    available: json['available'] as bool,
    totals: UsageTotals.fromJson(json['totals'] as Map<String, dynamic>),
    additionalProperties: UsageBot._extras(json, 'additionalProperties') == null
        ? const {}
        : UsageBot._readExtras(UsageBot._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$UsageBotToJson(UsageBot instance) => <String, dynamic>{
  'botId': instance.botId,
  'available': instance.available,
  'totals': instance.totals.toJson(),
};
