// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_registration_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PushRegistrationRequest _$PushRegistrationRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['provider', 'endpoint', 'webpushKeys'],
    requiredKeys: const ['provider'],
    disallowNullValues: const ['provider', 'endpoint', 'webpushKeys'],
  );
  return PushRegistrationRequest(
    provider: PushRegistrationRequest._read_provider(json['provider']),
    endpoint: json['endpoint'] as String?,
    webpushKeys: json['webpushKeys'] == null
        ? null
        : PushRegistrationRequestWebpushKeys.fromJson(
            json['webpushKeys'] as Map<String, dynamic>,
          ),
  );
}

Map<String, dynamic> _$PushRegistrationRequestToJson(
  PushRegistrationRequest instance,
) => <String, dynamic>{
  'provider': ?PushRegistrationRequest._write_provider(instance.provider),
  'endpoint': ?instance.endpoint,
  'webpushKeys': ?instance.webpushKeys?.toJson(),
};
