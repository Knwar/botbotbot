// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_webhook_enabled_response200.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetWebhookEnabledResponse200 _$SetWebhookEnabledResponse200FromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'enabled'],
    disallowNullValues: const ['name', 'enabled'],
  );
  return SetWebhookEnabledResponse200(
    name: json['name'] as String,
    enabled: json['enabled'] as bool,
    additionalProperties:
        SetWebhookEnabledResponse200._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : SetWebhookEnabledResponse200._readExtras(
            SetWebhookEnabledResponse200._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SetWebhookEnabledResponse200ToJson(
  SetWebhookEnabledResponse200 instance,
) => <String, dynamic>{'name': instance.name, 'enabled': instance.enabled};
