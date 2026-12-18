// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'complete_hermes_browser_sign_in_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CompleteHermesBrowserSignInRequest _$CompleteHermesBrowserSignInRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['code', 'state'],
    requiredKeys: const ['code', 'state'],
    disallowNullValues: const ['code', 'state'],
  );
  return CompleteHermesBrowserSignInRequest(
    code: json['code'] as String,
    state: json['state'] as String,
  );
}

Map<String, dynamic> _$CompleteHermesBrowserSignInRequestToJson(
  CompleteHermesBrowserSignInRequest instance,
) => <String, dynamic>{'code': instance.code, 'state': instance.state};
