// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_webhook_enabled_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetWebhookEnabledRequest _$SetWebhookEnabledRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['enabled'],
    requiredKeys: const ['enabled'],
    disallowNullValues: const ['enabled'],
  );
  return SetWebhookEnabledRequest(enabled: json['enabled'] as bool);
}

Map<String, dynamic> _$SetWebhookEnabledRequestToJson(
  SetWebhookEnabledRequest instance,
) => <String, dynamic>{'enabled': instance.enabled};
