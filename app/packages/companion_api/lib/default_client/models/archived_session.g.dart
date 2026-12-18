// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'archived_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ArchivedSession _$ArchivedSessionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'title', 'lastActive'],
    disallowNullValues: const ['id'],
  );
  return ArchivedSession(
    id: json['id'] as String,
    title: json['title'] as String?,
    lastActive: ArchivedSession._read_lastActive(json['lastActive']),
    additionalProperties:
        ArchivedSession._extras(json, 'additionalProperties') == null
        ? const {}
        : ArchivedSession._readExtras(
            ArchivedSession._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ArchivedSessionToJson(ArchivedSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'lastActive': ArchivedSession._write_lastActive(instance.lastActive),
    };
