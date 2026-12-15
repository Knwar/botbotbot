// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_chat_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SessionChatRequest _$SessionChatRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['message']);
  return SessionChatRequest(
    message: json['message'] as String?,
    additionalProperties:
        SessionChatRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : SessionChatRequest._readExtras(
            SessionChatRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SessionChatRequestToJson(SessionChatRequest instance) =>
    <String, dynamic>{'message': ?instance.message};
