// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webhook_created.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WebhookCreated _$WebhookCreatedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['webhook', 'secret'],
    disallowNullValues: const ['webhook', 'secret'],
  );
  return WebhookCreated(
    webhook: Webhook.fromJson(json['webhook'] as Map<String, dynamic>),
    secret: json['secret'] as String,
    additionalProperties:
        WebhookCreated._extras(json, 'additionalProperties') == null
        ? const {}
        : WebhookCreated._readExtras(
            WebhookCreated._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WebhookCreatedToJson(WebhookCreated instance) =>
    <String, dynamic>{
      'webhook': instance.webhook.toJson(),
      'secret': instance.secret,
    };
