// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'run_event.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RunEvent _$RunEventFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['run_id']);
  return RunEvent(
    runId: json['run_id'] as String?,
    additionalProperties: RunEvent._extras(json, 'additionalProperties') == null
        ? const {}
        : RunEvent._readExtras(RunEvent._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$RunEventToJson(RunEvent instance) => <String, dynamic>{
  'run_id': ?instance.runId,
};
