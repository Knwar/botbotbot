// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_duplicate.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotDuplicate _$BotDuplicateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['id', 'displayName'],
    requiredKeys: const ['id', 'displayName'],
    disallowNullValues: const ['id', 'displayName'],
  );
  return BotDuplicate(
    id: json['id'] as String,
    displayName: json['displayName'] as String,
  );
}

Map<String, dynamic> _$BotDuplicateToJson(BotDuplicate instance) =>
    <String, dynamic>{'id': instance.id, 'displayName': instance.displayName};
