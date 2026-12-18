// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gateway_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GatewayState _$GatewayStateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['state', 'running', 'activeSessions', 'platforms'],
    disallowNullValues: const [
      'state',
      'running',
      'activeSessions',
      'platforms',
    ],
  );
  return GatewayState(
    state: json['state'] as String,
    running: json['running'] as bool,
    activeSessions: GatewayState._read_activeSessions(json['activeSessions']),
    platforms: (json['platforms'] as List<dynamic>)
        .map((e) => GatewayPlatform.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        GatewayState._extras(json, 'additionalProperties') == null
        ? const {}
        : GatewayState._readExtras(
            GatewayState._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$GatewayStateToJson(GatewayState instance) =>
    <String, dynamic>{
      'state': instance.state,
      'running': instance.running,
      'activeSessions': ?GatewayState._write_activeSessions(
        instance.activeSessions,
      ),
      'platforms': instance.platforms.map((e) => e.toJson()).toList(),
    };
