// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gateway_platform.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GatewayPlatform _$GatewayPlatformFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'state'],
    disallowNullValues: const ['name', 'state'],
  );
  return GatewayPlatform(
    name: json['name'] as String,
    state: json['state'] as String,
    additionalProperties:
        GatewayPlatform._extras(json, 'additionalProperties') == null
        ? const {}
        : GatewayPlatform._readExtras(
            GatewayPlatform._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$GatewayPlatformToJson(GatewayPlatform instance) =>
    <String, dynamic>{'name': instance.name, 'state': instance.state};
