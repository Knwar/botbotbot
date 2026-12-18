// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_hermes_browser_sign_in_response200.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StartHermesBrowserSignInResponse200
_$StartHermesBrowserSignInResponse200FromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['authorizeUrl', 'state'],
    disallowNullValues: const ['authorizeUrl', 'state'],
  );
  return StartHermesBrowserSignInResponse200(
    authorizeUrl: json['authorizeUrl'] as String,
    state: json['state'] as String,
    additionalProperties:
        StartHermesBrowserSignInResponse200._extras(
              json,
              'additionalProperties',
            ) ==
            null
        ? const {}
        : StartHermesBrowserSignInResponse200._readExtras(
            StartHermesBrowserSignInResponse200._extras(
              json,
              'additionalProperties',
            ),
          ),
  );
}

Map<String, dynamic> _$StartHermesBrowserSignInResponse200ToJson(
  StartHermesBrowserSignInResponse200 instance,
) => <String, dynamic>{
  'authorizeUrl': instance.authorizeUrl,
  'state': instance.state,
};
