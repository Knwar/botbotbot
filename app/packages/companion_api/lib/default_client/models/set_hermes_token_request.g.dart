// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_hermes_token_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetHermesTokenRequest _$SetHermesTokenRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['token'],
    requiredKeys: const ['token'],
    disallowNullValues: const ['token'],
  );
  return SetHermesTokenRequest(token: json['token'] as String);
}

Map<String, dynamic> _$SetHermesTokenRequestToJson(
  SetHermesTokenRequest instance,
) => <String, dynamic>{'token': instance.token};
