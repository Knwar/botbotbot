// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'machine.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Machine _$MachineFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'hermesVersion',
      'overall',
      'gateway',
      'scheduler',
      'health',
      'memoryPressure',
      'diskPressure',
      'bots',
    ],
    disallowNullValues: const [
      'name',
      'hermesVersion',
      'overall',
      'gateway',
      'scheduler',
      'health',
      'bots',
    ],
  );
  return Machine(
    name: json['name'] as String,
    hermesVersion: json['hermesVersion'] as String,
    overall: json['overall'] as String,
    gateway: GatewayState.fromJson(json['gateway'] as Map<String, dynamic>),
    scheduler: Scheduler.fromJson(json['scheduler'] as Map<String, dynamic>),
    health: HealthCheck.fromJson(json['health'] as Map<String, dynamic>),
    memoryPressure: json['memoryPressure'] as String?,
    diskPressure: json['diskPressure'] as String?,
    bots: Machine._read_bots(json['bots']),
    additionalProperties: Machine._extras(json, 'additionalProperties') == null
        ? const {}
        : Machine._readExtras(Machine._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$MachineToJson(Machine instance) => <String, dynamic>{
  'name': instance.name,
  'hermesVersion': instance.hermesVersion,
  'overall': instance.overall,
  'gateway': instance.gateway.toJson(),
  'scheduler': instance.scheduler.toJson(),
  'health': instance.health.toJson(),
  'memoryPressure': instance.memoryPressure,
  'diskPressure': instance.diskPressure,
  'bots': ?Machine._write_bots(instance.bots),
};
