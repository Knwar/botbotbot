// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'key_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KeyStatus _$KeyStatusFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'isSet',
      'description',
      'provider',
      'url',
      'advanced',
    ],
    disallowNullValues: const ['name', 'isSet', 'description', 'advanced'],
  );
  return KeyStatus(
    name: json['name'] as String,
    isSet: json['isSet'] as bool,
    description: json['description'] as String,
    provider: json['provider'] as String?,
    url: json['url'] as String?,
    advanced: json['advanced'] as bool,
    additionalProperties:
        KeyStatus._extras(json, 'additionalProperties') == null
        ? const {}
        : KeyStatus._readExtras(
            KeyStatus._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$KeyStatusToJson(KeyStatus instance) => <String, dynamic>{
  'name': instance.name,
  'isSet': instance.isSet,
  'description': instance.description,
  'provider': instance.provider,
  'url': instance.url,
  'advanced': instance.advanced,
};
