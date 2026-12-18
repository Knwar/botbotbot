// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'key_set.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KeySet _$KeySetFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'isSet'],
    disallowNullValues: const ['name', 'isSet'],
  );
  return KeySet(
    name: json['name'] as String,
    isSet: json['isSet'] as bool,
    additionalProperties: KeySet._extras(json, 'additionalProperties') == null
        ? const {}
        : KeySet._readExtras(KeySet._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$KeySetToJson(KeySet instance) => <String, dynamic>{
  'name': instance.name,
  'isSet': instance.isSet,
};
