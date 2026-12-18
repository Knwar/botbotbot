// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'archived_sessions.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ArchivedSessions _$ArchivedSessionsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['sessions'],
    disallowNullValues: const ['sessions'],
  );
  return ArchivedSessions(
    sessions: (json['sessions'] as List<dynamic>)
        .map((e) => ArchivedSession.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        ArchivedSessions._extras(json, 'additionalProperties') == null
        ? const {}
        : ArchivedSessions._readExtras(
            ArchivedSessions._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ArchivedSessionsToJson(ArchivedSessions instance) =>
    <String, dynamic>{
      'sessions': instance.sessions.map((e) => e.toJson()).toList(),
    };
