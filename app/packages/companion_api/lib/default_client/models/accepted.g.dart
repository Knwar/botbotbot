// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accepted.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Accepted _$AcceptedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['accepted'],
    disallowNullValues: const ['accepted'],
  );
  return Accepted(
    accepted: json['accepted'] as bool,
    additionalProperties: Accepted._extras(json, 'additionalProperties') == null
        ? const {}
        : Accepted._readExtras(Accepted._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$AcceptedToJson(Accepted instance) => <String, dynamic>{
  'accepted': instance.accepted,
};
