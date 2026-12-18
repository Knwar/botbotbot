// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_check.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesCheck _$HermesCheckFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'status', 'detail'],
    disallowNullValues: const ['id', 'status'],
  );
  return HermesCheck(
    id: HermesCheck._read_id(json['id']),
    status: HermesCheck._read_status(json['status']),
    detail: json['detail'] as String?,
    additionalProperties:
        HermesCheck._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesCheck._readExtras(
            HermesCheck._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesCheckToJson(HermesCheck instance) =>
    <String, dynamic>{
      'id': ?HermesCheck._write_id(instance.id),
      'status': ?HermesCheck._write_status(instance.status),
      'detail': instance.detail,
    };
