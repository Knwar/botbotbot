// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_answer_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesAnswerResponse _$HermesAnswerResponseFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['ok', 'itemId', 'status'],
    requiredKeys: const ['ok', 'itemId', 'status'],
    disallowNullValues: const ['ok', 'itemId', 'status'],
  );
  return HermesAnswerResponse(
    ok: json['ok'] as bool,
    itemId: json['itemId'] as String,
    status: json['status'] as String,
  );
}

Map<String, dynamic> _$HermesAnswerResponseToJson(
  HermesAnswerResponse instance,
) => <String, dynamic>{
  'ok': instance.ok,
  'itemId': instance.itemId,
  'status': instance.status,
};
