// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_feature.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesFeature _$HermesFeatureFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'available', 'reason'],
    disallowNullValues: const ['id', 'available'],
  );
  return HermesFeature(
    id: HermesFeature._read_id(json['id']),
    available: json['available'] as bool,
    reason: json['reason'] as String?,
    additionalProperties:
        HermesFeature._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesFeature._readExtras(
            HermesFeature._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesFeatureToJson(HermesFeature instance) =>
    <String, dynamic>{
      'id': ?HermesFeature._write_id(instance.id),
      'available': instance.available,
      'reason': instance.reason,
    };
