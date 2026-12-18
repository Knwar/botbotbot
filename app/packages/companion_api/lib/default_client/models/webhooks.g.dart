// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webhooks.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Webhooks _$WebhooksFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'enabled',
      'botId',
      'publicBaseUrl',
      'listenerPort',
      'subscriptions',
      'runs',
    ],
    disallowNullValues: const [
      'enabled',
      'botId',
      'listenerPort',
      'subscriptions',
      'runs',
    ],
  );
  return Webhooks(
    enabled: json['enabled'] as bool,
    botId: json['botId'] as String,
    publicBaseUrl: json['publicBaseUrl'] as String?,
    listenerPort: Webhooks._read_listenerPort(json['listenerPort']),
    subscriptions: (json['subscriptions'] as List<dynamic>)
        .map((e) => Webhook.fromJson(e as Map<String, dynamic>))
        .toList(),
    runs: (json['runs'] as List<dynamic>)
        .map((e) => WebhookRun.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: Webhooks._extras(json, 'additionalProperties') == null
        ? const {}
        : Webhooks._readExtras(Webhooks._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$WebhooksToJson(Webhooks instance) => <String, dynamic>{
  'enabled': instance.enabled,
  'botId': instance.botId,
  'publicBaseUrl': instance.publicBaseUrl,
  'listenerPort': ?Webhooks._write_listenerPort(instance.listenerPort),
  'subscriptions': instance.subscriptions.map((e) => e.toJson()).toList(),
  'runs': instance.runs.map((e) => e.toJson()).toList(),
};
