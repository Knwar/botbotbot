// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transcript.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Transcript _$TranscriptFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['text'],
    requiredKeys: const ['text'],
    disallowNullValues: const ['text'],
  );
  return Transcript(text: json['text'] as String);
}

Map<String, dynamic> _$TranscriptToJson(Transcript instance) =>
    <String, dynamic>{'text': instance.text};
