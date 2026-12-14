// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pair_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PairResponse _$PairResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['deviceId', 'token', 'scopes', 'companionVersion'],
    requiredKeys: const ['deviceId', 'token', 'scopes', 'companionVersion'],
    disallowNullValues: const [
      'deviceId',
      'token',
      'scopes',
      'companionVersion',
    ],
  );
  return PairResponse(
    deviceId: json['deviceId'] as String,
    token: json['token'] as String,
    scopes: PairResponse._read_scopes(json['scopes']),
    companionVersion: json['companionVersion'] as String,
  );
}

Map<String, dynamic> _$PairResponseToJson(PairResponse instance) =>
    <String, dynamic>{
      'deviceId': instance.deviceId,
      'token': instance.token,
      'scopes': ?PairResponse._write_scopes(instance.scopes),
      'companionVersion': instance.companionVersion,
    };
