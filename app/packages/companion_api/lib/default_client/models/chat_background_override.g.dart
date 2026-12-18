// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_background_override.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatBackgroundOverride _$ChatBackgroundOverrideFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['sessionId', 'background'],
    requiredKeys: const ['sessionId', 'background'],
    disallowNullValues: const ['sessionId', 'background'],
  );
  return ChatBackgroundOverride(
    sessionId: json['sessionId'] as String,
    background: ChatBackground.fromJson(
      json['background'] as Map<String, dynamic>,
    ),
  );
}

Map<String, dynamic> _$ChatBackgroundOverrideToJson(
  ChatBackgroundOverride instance,
) => <String, dynamic>{
  'sessionId': instance.sessionId,
  'background': instance.background.toJson(),
};
