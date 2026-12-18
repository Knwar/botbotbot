// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pairing_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PairingRequest _$PairingRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'botId',
      'platform',
      'requestId',
      'userId',
      'userName',
      'firstSeenAt',
    ],
    disallowNullValues: const [
      'botId',
      'platform',
      'requestId',
      'userId',
      'firstSeenAt',
    ],
  );
  return PairingRequest(
    botId: json['botId'] as String,
    platform: json['platform'] as String,
    requestId: json['requestId'] as String,
    userId: json['userId'] as String,
    userName: json['userName'] as String?,
    firstSeenAt: PairingRequest._read_firstSeenAt(json['firstSeenAt']),
    additionalProperties:
        PairingRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : PairingRequest._readExtras(
            PairingRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PairingRequestToJson(PairingRequest instance) =>
    <String, dynamic>{
      'botId': instance.botId,
      'platform': instance.platform,
      'requestId': instance.requestId,
      'userId': instance.userId,
      'userName': instance.userName,
      'firstSeenAt': ?PairingRequest._write_firstSeenAt(instance.firstSeenAt),
    };
