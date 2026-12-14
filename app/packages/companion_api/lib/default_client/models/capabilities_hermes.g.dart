// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capabilities_hermes.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CapabilitiesHermes _$CapabilitiesHermesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['version', 'testedRange', 'inRange'],
    disallowNullValues: const ['version', 'testedRange', 'inRange'],
  );
  return CapabilitiesHermes(
    version: json['version'] as String,
    testedRange: CapabilitiesHermesTestedRange.fromJson(
      json['testedRange'] as Map<String, dynamic>,
    ),
    inRange: json['inRange'] as bool,
    additionalProperties:
        CapabilitiesHermes._extras(json, 'additionalProperties') == null
        ? const {}
        : CapabilitiesHermes._readExtras(
            CapabilitiesHermes._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CapabilitiesHermesToJson(CapabilitiesHermes instance) =>
    <String, dynamic>{
      'version': instance.version,
      'testedRange': instance.testedRange.toJson(),
      'inRange': instance.inRange,
    };
