// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'other_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OtherSession _$OtherSessionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'source',
      'title',
      'preview',
      'lastActive',
      'messageCount',
    ],
    disallowNullValues: const ['id', 'source', 'messageCount'],
  );
  return OtherSession(
    id: json['id'] as String,
    source: json['source'] as String,
    title: json['title'] as String?,
    preview: json['preview'] as String?,
    lastActive: OtherSession._read_lastActive(json['lastActive']),
    messageCount: OtherSession._read_messageCount(json['messageCount']),
    additionalProperties:
        OtherSession._extras(json, 'additionalProperties') == null
        ? const {}
        : OtherSession._readExtras(
            OtherSession._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OtherSessionToJson(OtherSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'source': instance.source,
      'title': instance.title,
      'preview': instance.preview,
      'lastActive': OtherSession._write_lastActive(instance.lastActive),
      'messageCount': ?OtherSession._write_messageCount(instance.messageCount),
    };
