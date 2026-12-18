// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fix_hermes_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FixHermesRequest _$FixHermesRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['confirm'],
    requiredKeys: const ['confirm'],
    disallowNullValues: const ['confirm'],
  );
  return FixHermesRequest(confirm: json['confirm'] as bool);
}

Map<String, dynamic> _$FixHermesRequestToJson(FixHermesRequest instance) =>
    <String, dynamic>{'confirm': instance.confirm};
