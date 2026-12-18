// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_sign_in.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesSignIn _$HermesSignInFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'kind',
      'signedIn',
      'fromEnv',
      'user',
      'provider',
      'expiresAt',
      'providers',
      'webPublicUrl',
    ],
    disallowNullValues: const ['kind', 'signedIn', 'fromEnv', 'providers'],
  );
  return HermesSignIn(
    kind: HermesSignIn._read_kind(json['kind']),
    signedIn: json['signedIn'] as bool,
    fromEnv: json['fromEnv'] as bool,
    user: json['user'] as String?,
    provider: json['provider'] as String?,
    expiresAt: HermesSignIn._read_expiresAt(json['expiresAt']),
    providers: (json['providers'] as List<dynamic>)
        .map(
          (e) => HermesSignInProvidersItem.fromJson(e as Map<String, dynamic>),
        )
        .toList(),
    webPublicUrl: json['webPublicUrl'] as String?,
    additionalProperties:
        HermesSignIn._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesSignIn._readExtras(
            HermesSignIn._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesSignInToJson(HermesSignIn instance) =>
    <String, dynamic>{
      'kind': ?HermesSignIn._write_kind(instance.kind),
      'signedIn': instance.signedIn,
      'fromEnv': instance.fromEnv,
      'user': instance.user,
      'provider': instance.provider,
      'expiresAt': HermesSignIn._write_expiresAt(instance.expiresAt),
      'providers': instance.providers.map((e) => e.toJson()).toList(),
      'webPublicUrl': instance.webPublicUrl,
    };
