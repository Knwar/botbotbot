// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_platform_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingPlatformUpdate _$MessagingPlatformUpdateFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['enabled', 'values', 'clear'],
    disallowNullValues: const ['enabled', 'values', 'clear'],
  );
  return MessagingPlatformUpdate(
    enabled: json['enabled'] as bool?,
    values: (json['values'] as Map<String, dynamic>?)?.map(
      (k, e) => MapEntry(k, e as String),
    ),
    clear: (json['clear'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$MessagingPlatformUpdateToJson(
  MessagingPlatformUpdate instance,
) => <String, dynamic>{
  'enabled': ?instance.enabled,
  'values': ?instance.values,
  'clear': ?instance.clear,
};
