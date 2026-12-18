// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SessionUpdate _$SessionUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['title', 'pinned', 'archived', 'hidden', 'unread'],
    disallowNullValues: const [
      'title',
      'pinned',
      'archived',
      'hidden',
      'unread',
    ],
  );
  return SessionUpdate(
    title: json['title'] as String?,
    pinned: json['pinned'] as bool?,
    archived: json['archived'] as bool?,
    hidden: json['hidden'] as bool?,
    unread: json['unread'] as bool?,
  );
}

Map<String, dynamic> _$SessionUpdateToJson(SessionUpdate instance) =>
    <String, dynamic>{
      'title': ?instance.title,
      'pinned': ?instance.pinned,
      'archived': ?instance.archived,
      'hidden': ?instance.hidden,
      'unread': ?instance.unread,
    };
