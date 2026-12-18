// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_sign_in_providers_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesSignInProvidersItem _$HermesSignInProvidersItemFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'displayName', 'password'],
    disallowNullValues: const ['name', 'displayName', 'password'],
  );
  return HermesSignInProvidersItem(
    name: json['name'] as String,
    displayName: json['displayName'] as String,
    password: json['password'] as bool,
    additionalProperties:
        HermesSignInProvidersItem._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesSignInProvidersItem._readExtras(
            HermesSignInProvidersItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesSignInProvidersItemToJson(
  HermesSignInProvidersItem instance,
) => <String, dynamic>{
  'name': instance.name,
  'displayName': instance.displayName,
  'password': instance.password,
};
