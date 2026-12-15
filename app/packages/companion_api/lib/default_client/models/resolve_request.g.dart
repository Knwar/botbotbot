// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'resolve_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ResolveRequest _$ResolveRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['choice', 'answer', 'choiceId', 'dismiss'],
    disallowNullValues: const ['choice', 'answer', 'choiceId', 'dismiss'],
  );
  return ResolveRequest(
    choice: ResolveRequest._read_choice(json['choice']),
    answer: json['answer'] as String?,
    choiceId: json['choiceId'] as String?,
    dismiss: ResolveRequest._read_dismiss(json['dismiss']),
  );
}

Map<String, dynamic> _$ResolveRequestToJson(ResolveRequest instance) =>
    <String, dynamic>{
      'choice': ?ResolveRequest._write_choice(instance.choice),
      'answer': ?instance.answer,
      'choiceId': ?instance.choiceId,
      'dismiss': ?ResolveRequest._write_dismiss(instance.dismiss),
    };
