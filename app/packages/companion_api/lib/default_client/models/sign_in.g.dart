// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_in.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SignIn _$SignInFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'sessionId',
      'userCode',
      'verificationUrl',
      'expiresIn',
      'pollInterval',
    ],
    disallowNullValues: const [
      'sessionId',
      'verificationUrl',
      'expiresIn',
      'pollInterval',
    ],
  );
  return SignIn(
    sessionId: json['sessionId'] as String,
    userCode: json['userCode'] as String?,
    verificationUrl: json['verificationUrl'] as String,
    expiresIn: json['expiresIn'] as num,
    pollInterval: json['pollInterval'] as num,
    additionalProperties: SignIn._extras(json, 'additionalProperties') == null
        ? const {}
        : SignIn._readExtras(SignIn._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$SignInToJson(SignIn instance) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'userCode': instance.userCode,
  'verificationUrl': instance.verificationUrl,
  'expiresIn': instance.expiresIn,
  'pollInterval': instance.pollInterval,
};
