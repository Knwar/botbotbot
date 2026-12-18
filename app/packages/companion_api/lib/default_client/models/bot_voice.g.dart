// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_voice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotVoice _$BotVoiceFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['speechToText', 'readAloud'],
    requiredKeys: const ['speechToText', 'readAloud'],
    disallowNullValues: const ['speechToText', 'readAloud'],
  );
  return BotVoice(
    speechToText: VoiceDirection.fromJson(
      json['speechToText'] as Map<String, dynamic>,
    ),
    readAloud: VoiceDirection.fromJson(
      json['readAloud'] as Map<String, dynamic>,
    ),
  );
}

Map<String, dynamic> _$BotVoiceToJson(BotVoice instance) => <String, dynamic>{
  'speechToText': instance.speechToText.toJson(),
  'readAloud': instance.readAloud.toJson(),
};
