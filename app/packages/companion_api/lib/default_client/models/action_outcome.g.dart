// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'action_outcome.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActionOutcome _$ActionOutcomeFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['outcome'],
    requiredKeys: const ['outcome'],
    disallowNullValues: const ['outcome'],
  );
  return ActionOutcome(outcome: ActionOutcome._read_outcome(json['outcome']));
}

Map<String, dynamic> _$ActionOutcomeToJson(ActionOutcome instance) =>
    <String, dynamic>{
      'outcome': ?ActionOutcome._write_outcome(instance.outcome),
    };
