// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_platform.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingPlatform _$MessagingPlatformFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'description',
      'docsUrl',
      'enabled',
      'configured',
      'state',
      'errorMessage',
      'gatewayRunning',
      'fields',
      'whatsappMode',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'description',
      'enabled',
      'configured',
      'state',
      'gatewayRunning',
      'fields',
    ],
  );
  return MessagingPlatform(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    docsUrl: json['docsUrl'] as String?,
    enabled: json['enabled'] as bool,
    configured: json['configured'] as bool,
    state: json['state'] as String,
    errorMessage: json['errorMessage'] as String?,
    gatewayRunning: json['gatewayRunning'] as bool,
    fields: (json['fields'] as List<dynamic>)
        .map((e) => MessagingField.fromJson(e as Map<String, dynamic>))
        .toList(),
    whatsappMode: json['whatsappMode'] as String?,
    additionalProperties:
        MessagingPlatform._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingPlatform._readExtras(
            MessagingPlatform._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingPlatformToJson(MessagingPlatform instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'docsUrl': instance.docsUrl,
      'enabled': instance.enabled,
      'configured': instance.configured,
      'state': instance.state,
      'errorMessage': instance.errorMessage,
      'gatewayRunning': instance.gatewayRunning,
      'fields': instance.fields.map((e) => e.toJson()).toList(),
      'whatsappMode': instance.whatsappMode,
    };
