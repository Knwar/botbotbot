// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_hermes_browser_sign_in_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StartHermesBrowserSignInRequest _$StartHermesBrowserSignInRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['redirectUri', 'provider'],
    requiredKeys: const ['redirectUri'],
    disallowNullValues: const ['redirectUri', 'provider'],
  );
  return StartHermesBrowserSignInRequest(
    redirectUri: json['redirectUri'] as String,
    provider: json['provider'] as String?,
  );
}

Map<String, dynamic> _$StartHermesBrowserSignInRequestToJson(
  StartHermesBrowserSignInRequest instance,
) => <String, dynamic>{
  'redirectUri': instance.redirectUri,
  'provider': ?instance.provider,
};
