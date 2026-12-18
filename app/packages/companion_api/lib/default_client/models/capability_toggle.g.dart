// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capability_toggle.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CapabilityToggle _$CapabilityToggleFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['enabled', 'bots'],
    requiredKeys: const ['enabled'],
    disallowNullValues: const ['enabled', 'bots'],
  );
  return CapabilityToggle(
    enabled: json['enabled'] as bool,
    bots: (json['bots'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$CapabilityToggleToJson(CapabilityToggle instance) =>
    <String, dynamic>{'enabled': instance.enabled, 'bots': ?instance.bots};
