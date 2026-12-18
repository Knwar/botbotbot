// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pairing_revoke.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PairingRevoke _$PairingRevokeFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['platform', 'userId'],
    requiredKeys: const ['platform', 'userId'],
    disallowNullValues: const ['platform', 'userId'],
  );
  return PairingRevoke(
    platform: json['platform'] as String,
    userId: json['userId'] as String,
  );
}

Map<String, dynamic> _$PairingRevokeToJson(PairingRevoke instance) =>
    <String, dynamic>{'platform': instance.platform, 'userId': instance.userId};
