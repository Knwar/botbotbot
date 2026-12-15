// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'run_create.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RunCreate _$RunCreateFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['session_id']);
  return RunCreate(
    input: json['input'],
    sessionId: json['session_id'] as String?,
    additionalProperties:
        RunCreate._extras(json, 'additionalProperties') == null
        ? const {}
        : RunCreate._readExtras(
            RunCreate._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RunCreateToJson(RunCreate instance) => <String, dynamic>{
  'input': ?instance.input,
  'session_id': ?instance.sessionId,
};
