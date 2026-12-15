// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'retry_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RetryResponse _$RetryResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(json, allowedKeys: const ['runId'], requiredKeys: const ['runId']);
  return RetryResponse(runId: json['runId'] as String?);
}

Map<String, dynamic> _$RetryResponseToJson(RetryResponse instance) =>
    <String, dynamic>{'runId': instance.runId};
