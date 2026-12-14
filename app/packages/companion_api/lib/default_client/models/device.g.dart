// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Device _$DeviceFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'id',
      'name',
      'platform',
      'scopes',
      'createdAt',
      'lastSeenAt',
      'rotatedAt',
      'revokedAt',
    ],
    requiredKeys: const [
      'id',
      'name',
      'platform',
      'scopes',
      'createdAt',
      'lastSeenAt',
      'rotatedAt',
      'revokedAt',
    ],
    disallowNullValues: const ['id', 'name', 'platform', 'scopes', 'createdAt'],
  );
  return Device(
    id: json['id'] as String,
    name: json['name'] as String,
    platform: json['platform'] as String,
    scopes: Device._read_scopes(json['scopes']),
    createdAt: Device._read_createdAt(json['createdAt']),
    lastSeenAt: Device._read_lastSeenAt(json['lastSeenAt']),
    rotatedAt: Device._read_rotatedAt(json['rotatedAt']),
    revokedAt: Device._read_revokedAt(json['revokedAt']),
  );
}

Map<String, dynamic> _$DeviceToJson(Device instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'platform': instance.platform,
  'scopes': ?Device._write_scopes(instance.scopes),
  'createdAt': ?Device._write_createdAt(instance.createdAt),
  'lastSeenAt': Device._write_lastSeenAt(instance.lastSeenAt),
  'rotatedAt': Device._write_rotatedAt(instance.rotatedAt),
  'revokedAt': Device._write_revokedAt(instance.revokedAt),
};
