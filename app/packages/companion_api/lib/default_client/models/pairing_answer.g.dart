// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pairing_answer.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PairingAnswer _$PairingAnswerFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['platform', 'requestId'],
    requiredKeys: const ['platform', 'requestId'],
    disallowNullValues: const ['platform', 'requestId'],
  );
  return PairingAnswer(
    platform: json['platform'] as String,
    requestId: json['requestId'] as String,
  );
}

Map<String, dynamic> _$PairingAnswerToJson(PairingAnswer instance) =>
    <String, dynamic>{
      'platform': instance.platform,
      'requestId': instance.requestId,
    };
