// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rotate_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RotateResponse _$RotateResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['token'],
    requiredKeys: const ['token'],
    disallowNullValues: const ['token'],
  );
  return RotateResponse(token: json['token'] as String);
}

Map<String, dynamic> _$RotateResponseToJson(RotateResponse instance) =>
    <String, dynamic>{'token': instance.token};
