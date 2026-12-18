// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Activity _$ActivityFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['webhookRuns', 'running', 'upNext', 'recent'],
    disallowNullValues: const ['webhookRuns', 'running', 'upNext', 'recent'],
  );
  return Activity(
    webhookRuns: (json['webhookRuns'] as List<dynamic>)
        .map((e) => WebhookRun.fromJson(e as Map<String, dynamic>))
        .toList(),
    running: (json['running'] as List<dynamic>)
        .map((e) => ActivityRunning.fromJson(e as Map<String, dynamic>))
        .toList(),
    upNext: (json['upNext'] as List<dynamic>)
        .map((e) => ActivityUpNext.fromJson(e as Map<String, dynamic>))
        .toList(),
    recent: (json['recent'] as List<dynamic>)
        .map((e) => ActivityRecent.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: Activity._extras(json, 'additionalProperties') == null
        ? const {}
        : Activity._readExtras(Activity._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$ActivityToJson(Activity instance) => <String, dynamic>{
  'webhookRuns': instance.webhookRuns.map((e) => e.toJson()).toList(),
  'running': instance.running.map((e) => e.toJson()).toList(),
  'upNext': instance.upNext.map((e) => e.toJson()).toList(),
  'recent': instance.recent.map((e) => e.toJson()).toList(),
};
