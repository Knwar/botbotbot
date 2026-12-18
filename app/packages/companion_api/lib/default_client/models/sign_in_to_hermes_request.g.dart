// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_in_to_hermes_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SignInToHermesRequest _$SignInToHermesRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['username', 'password', 'provider'],
    requiredKeys: const ['username', 'password'],
    disallowNullValues: const ['username', 'password', 'provider'],
  );
  return SignInToHermesRequest(
    username: json['username'] as String,
    password: json['password'] as String,
    provider: json['provider'] as String?,
  );
}

Map<String, dynamic> _$SignInToHermesRequestToJson(
  SignInToHermesRequest instance,
) => <String, dynamic>{
  'username': instance.username,
  'password': instance.password,
  'provider': ?instance.provider,
};
