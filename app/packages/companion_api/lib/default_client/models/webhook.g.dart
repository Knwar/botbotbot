// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webhook.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Webhook _$WebhookFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'description',
      'prompt',
      'deliver',
      'deliverOnly',
      'events',
      'signature',
      'createdAt',
      'enabled',
      'secretSet',
      'path',
      'url',
      'botId',
      'lastRunAt',
    ],
    disallowNullValues: const [
      'name',
      'description',
      'prompt',
      'deliver',
      'deliverOnly',
      'events',
      'enabled',
      'secretSet',
      'path',
      'botId',
    ],
  );
  return Webhook(
    name: json['name'] as String,
    description: json['description'] as String,
    prompt: json['prompt'] as String,
    deliver: json['deliver'] as String,
    deliverOnly: json['deliverOnly'] as bool,
    events: (json['events'] as List<dynamic>).map((e) => e as String).toList(),
    signature: json['signature'] as String?,
    createdAt: Webhook._read_createdAt(json['createdAt']),
    enabled: json['enabled'] as bool,
    secretSet: json['secretSet'] as bool,
    path: json['path'] as String,
    url: json['url'] as String?,
    botId: json['botId'] as String,
    lastRunAt: Webhook._read_lastRunAt(json['lastRunAt']),
    additionalProperties: Webhook._extras(json, 'additionalProperties') == null
        ? const {}
        : Webhook._readExtras(Webhook._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$WebhookToJson(Webhook instance) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'prompt': instance.prompt,
  'deliver': instance.deliver,
  'deliverOnly': instance.deliverOnly,
  'events': instance.events,
  'signature': instance.signature,
  'createdAt': Webhook._write_createdAt(instance.createdAt),
  'enabled': instance.enabled,
  'secretSet': instance.secretSet,
  'path': instance.path,
  'url': instance.url,
  'botId': instance.botId,
  'lastRunAt': Webhook._write_lastRunAt(instance.lastRunAt),
};
