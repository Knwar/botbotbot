// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SessionMessage _$SessionMessageFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['role']);
  return SessionMessage(
    role: json['role'] as String?,
    content: json['content'],
    additionalProperties:
        SessionMessage._extras(json, 'additionalProperties') == null
        ? const {}
        : SessionMessage._readExtras(
            SessionMessage._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SessionMessageToJson(SessionMessage instance) =>
    <String, dynamic>{'role': ?instance.role, 'content': ?instance.content};
