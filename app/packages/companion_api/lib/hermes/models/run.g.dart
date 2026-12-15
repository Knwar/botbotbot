// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'run.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Run _$RunFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['run_id', 'id', 'status']);
  return Run(
    runId: json['run_id'] as String?,
    id: json['id'] as String?,
    status: json['status'] as String?,
    additionalProperties: Run._extras(json, 'additionalProperties') == null
        ? const {}
        : Run._readExtras(Run._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$RunToJson(Run instance) => <String, dynamic>{
  'run_id': ?instance.runId,
  'id': ?instance.id,
  'status': ?instance.status,
};
