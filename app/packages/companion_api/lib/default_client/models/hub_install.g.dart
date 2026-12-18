// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hub_install.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HubInstall _$HubInstallFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['identifier', 'bots'],
    requiredKeys: const ['identifier'],
    disallowNullValues: const ['identifier', 'bots'],
  );
  return HubInstall(
    identifier: json['identifier'] as String,
    bots: (json['bots'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$HubInstallToJson(HubInstall instance) =>
    <String, dynamic>{
      'identifier': instance.identifier,
      'bots': ?instance.bots,
    };
