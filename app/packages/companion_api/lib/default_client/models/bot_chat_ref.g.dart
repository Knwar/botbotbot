// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_chat_ref.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotChatRef _$BotChatRefFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['sessionId'],
    disallowNullValues: const ['sessionId'],
  );
  return BotChatRef(
    sessionId: json['sessionId'] as String,
    additionalProperties:
        BotChatRef._extras(json, 'additionalProperties') == null
        ? const {}
        : BotChatRef._readExtras(
            BotChatRef._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$BotChatRefToJson(BotChatRef instance) =>
    <String, dynamic>{'sessionId': instance.sessionId};
