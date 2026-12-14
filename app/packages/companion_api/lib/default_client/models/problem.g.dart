// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'problem.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Problem _$ProblemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['type', 'title', 'status', 'code', 'correlationId'],
    disallowNullValues: const [
      'type',
      'title',
      'status',
      'code',
      'detail',
      'correlationId',
      'retryAfter',
    ],
  );
  return Problem(
    type: json['type'] as String,
    title: json['title'] as String,
    status: Problem._read_status(json['status']),
    code: json['code'] as String,
    detail: json['detail'] as String?,
    correlationId: json['correlationId'] as String,
    retryAfter: Problem._read_retryAfter(json['retryAfter']),
    additionalProperties: Problem._extras(json, 'additionalProperties') == null
        ? const {}
        : Problem._readExtras(Problem._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$ProblemToJson(Problem instance) => <String, dynamic>{
  'type': instance.type,
  'title': instance.title,
  'status': ?Problem._write_status(instance.status),
  'code': instance.code,
  'detail': ?instance.detail,
  'correlationId': instance.correlationId,
  'retryAfter': ?Problem._write_retryAfter(instance.retryAfter),
};
