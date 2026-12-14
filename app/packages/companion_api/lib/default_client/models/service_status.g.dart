// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'service_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ServiceStatus _$ServiceStatusFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'status',
      'companionVersion',
      'hermesReachable',
      'hermesVersionChecked',
    ],
    requiredKeys: const [
      'status',
      'companionVersion',
      'hermesReachable',
      'hermesVersionChecked',
    ],
    disallowNullValues: const [
      'status',
      'companionVersion',
      'hermesReachable',
      'hermesVersionChecked',
    ],
  );
  return ServiceStatus(
    status: ServiceStatus._read_status(json['status']),
    companionVersion: json['companionVersion'] as String,
    hermesReachable: json['hermesReachable'] as bool,
    hermesVersionChecked: json['hermesVersionChecked'] as bool,
  );
}

Map<String, dynamic> _$ServiceStatusToJson(ServiceStatus instance) =>
    <String, dynamic>{
      'status': ?ServiceStatus._write_status(instance.status),
      'companionVersion': instance.companionVersion,
      'hermesReachable': instance.hermesReachable,
      'hermesVersionChecked': instance.hermesVersionChecked,
    };
