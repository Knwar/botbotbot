// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_chat_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SessionChatRequest _$SessionChatRequestFromJson(Map<String, dynamic> json) =>
    SessionChatRequest(
      message: !json.containsKey('message')
          ? null
          : SessionChatRequest._read_message(json['message']),
      additionalProperties:
          SessionChatRequest._extras(json, 'additionalProperties') == null
          ? const {}
          : SessionChatRequest._readExtras(
              SessionChatRequest._extras(json, 'additionalProperties'),
            ),
    );

Map<String, dynamic> _$SessionChatRequestToJson(SessionChatRequest instance) =>
    <String, dynamic>{
      if (instance.message case final $value?)
        'message': SessionChatRequest._write_message($value),
    };
