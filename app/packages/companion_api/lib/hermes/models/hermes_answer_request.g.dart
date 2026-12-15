// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_answer_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesAnswerRequest _$HermesAnswerRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['prompt_id'],
    disallowNullValues: const [
      'prompt_id',
      'execution_generation',
      'choice',
      'answer',
      'choice_id',
    ],
  );
  return HermesAnswerRequest(
    promptId: json['prompt_id'] as String,
    executionGeneration: HermesAnswerRequest._read_executionGeneration(
      json['execution_generation'],
    ),
    choice: HermesAnswerRequest._read_choice(json['choice']),
    answer: json['answer'] as String?,
    choiceId: json['choice_id'] as String?,
    additionalProperties:
        HermesAnswerRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesAnswerRequest._readExtras(
            HermesAnswerRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesAnswerRequestToJson(
  HermesAnswerRequest instance,
) => <String, dynamic>{
  'prompt_id': instance.promptId,
  'execution_generation': ?HermesAnswerRequest._write_executionGeneration(
    instance.executionGeneration,
  ),
  'choice': ?HermesAnswerRequest._write_choice(instance.choice),
  'answer': ?instance.answer,
  'choice_id': ?instance.choiceId,
};
