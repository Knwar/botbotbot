// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webhooks_enabled.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WebhooksEnabled _$WebhooksEnabledFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['enabled', 'restartRequired'],
    disallowNullValues: const ['enabled', 'restartRequired'],
  );
  return WebhooksEnabled(
    enabled: json['enabled'] as bool,
    restartRequired: json['restartRequired'] as bool,
    additionalProperties:
        WebhooksEnabled._extras(json, 'additionalProperties') == null
        ? const {}
        : WebhooksEnabled._readExtras(
            WebhooksEnabled._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WebhooksEnabledToJson(WebhooksEnabled instance) =>
    <String, dynamic>{
      'enabled': instance.enabled,
      'restartRequired': instance.restartRequired,
    };
