// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_clip.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VoiceClip _$VoiceClipFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['audio', 'mimeType'],
    requiredKeys: const ['audio', 'mimeType'],
    disallowNullValues: const ['audio', 'mimeType'],
  );
  return VoiceClip(
    audio: json['audio'] as String,
    mimeType: json['mimeType'] as String,
  );
}

Map<String, dynamic> _$VoiceClipToJson(VoiceClip instance) => <String, dynamic>{
  'audio': instance.audio,
  'mimeType': instance.mimeType,
};
