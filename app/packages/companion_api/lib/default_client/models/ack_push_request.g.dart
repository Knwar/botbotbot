// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ack_push_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AckPushRequest _$AckPushRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['msgId'],
    requiredKeys: const ['msgId'],
    disallowNullValues: const ['msgId'],
  );
  return AckPushRequest(msgId: json['msgId'] as String);
}

Map<String, dynamic> _$AckPushRequestToJson(AckPushRequest instance) =>
    <String, dynamic>{'msgId': instance.msgId};
