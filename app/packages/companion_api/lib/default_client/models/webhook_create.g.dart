// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webhook_create.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WebhookCreate _$WebhookCreateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'name',
      'prompt',
      'description',
      'deliver',
      'deliverChatId',
      'deliverOnly',
      'events',
      'signature',
    ],
    requiredKeys: const ['name', 'prompt'],
    disallowNullValues: const [
      'name',
      'prompt',
      'description',
      'deliver',
      'deliverChatId',
      'deliverOnly',
      'events',
      'signature',
    ],
  );
  return WebhookCreate(
    name: json['name'] as String,
    prompt: json['prompt'] as String,
    description: json['description'] as String?,
    deliver: WebhookCreate._read_deliver(json['deliver']),
    deliverChatId: json['deliverChatId'] as String?,
    deliverOnly: json['deliverOnly'] as bool?,
    events: (json['events'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    signature: WebhookCreate._read_signature(json['signature']),
  );
}

Map<String, dynamic> _$WebhookCreateToJson(WebhookCreate instance) =>
    <String, dynamic>{
      'name': instance.name,
      'prompt': instance.prompt,
      'description': ?instance.description,
      'deliver': ?WebhookCreate._write_deliver(instance.deliver),
      'deliverChatId': ?instance.deliverChatId,
      'deliverOnly': ?instance.deliverOnly,
      'events': ?instance.events,
      'signature': ?WebhookCreate._write_signature(instance.signature),
    };
