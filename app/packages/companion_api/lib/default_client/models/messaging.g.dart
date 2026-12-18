// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Messaging _$MessagingFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['gatewayRunning', 'platforms', 'available'],
    disallowNullValues: const ['gatewayRunning', 'platforms', 'available'],
  );
  return Messaging(
    gatewayRunning: json['gatewayRunning'] as bool,
    platforms: (json['platforms'] as List<dynamic>)
        .map((e) => MessagingPlatform.fromJson(e as Map<String, dynamic>))
        .toList(),
    available: (json['available'] as List<dynamic>)
        .map((e) => MessagingCatalogEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        Messaging._extras(json, 'additionalProperties') == null
        ? const {}
        : Messaging._readExtras(
            Messaging._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingToJson(Messaging instance) => <String, dynamic>{
  'gatewayRunning': instance.gatewayRunning,
  'platforms': instance.platforms.map((e) => e.toJson()).toList(),
  'available': instance.available.map((e) => e.toJson()).toList(),
};
