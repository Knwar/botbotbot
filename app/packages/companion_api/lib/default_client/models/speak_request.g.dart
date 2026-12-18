// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'speak_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SpeakRequest _$SpeakRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['text'],
    requiredKeys: const ['text'],
    disallowNullValues: const ['text'],
  );
  return SpeakRequest(text: json['text'] as String);
}

Map<String, dynamic> _$SpeakRequestToJson(SpeakRequest instance) =>
    <String, dynamic>{'text': instance.text};
