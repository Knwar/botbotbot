// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_action.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PushAction _$PushActionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['label', 'choice', 'token'],
    requiredKeys: const ['label', 'choice', 'token'],
    disallowNullValues: const ['label', 'choice', 'token'],
  );
  return PushAction(
    label: json['label'] as String,
    choice: PushAction._read_choice(json['choice']),
    token: json['token'] as String,
  );
}

Map<String, dynamic> _$PushActionToJson(PushAction instance) =>
    <String, dynamic>{
      'label': instance.label,
      'choice': ?PushAction._write_choice(instance.choice),
      'token': instance.token,
    };
