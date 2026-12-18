// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'other_sessions.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OtherSessions _$OtherSessionsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['sessions', 'hasMore'],
    disallowNullValues: const ['sessions', 'hasMore'],
  );
  return OtherSessions(
    sessions: (json['sessions'] as List<dynamic>)
        .map((e) => OtherSession.fromJson(e as Map<String, dynamic>))
        .toList(),
    hasMore: json['hasMore'] as bool,
    additionalProperties:
        OtherSessions._extras(json, 'additionalProperties') == null
        ? const {}
        : OtherSessions._readExtras(
            OtherSessions._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$OtherSessionsToJson(OtherSessions instance) =>
    <String, dynamic>{
      'sessions': instance.sessions.map((e) => e.toJson()).toList(),
      'hasMore': instance.hasMore,
    };
