// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spoken_audio.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SpokenAudio _$SpokenAudioFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['audio', 'mimeType'],
    requiredKeys: const ['audio', 'mimeType'],
    disallowNullValues: const ['audio', 'mimeType'],
  );
  return SpokenAudio(
    audio: json['audio'] as String,
    mimeType: json['mimeType'] as String,
  );
}

Map<String, dynamic> _$SpokenAudioToJson(SpokenAudio instance) =>
    <String, dynamic>{'audio': instance.audio, 'mimeType': instance.mimeType};
