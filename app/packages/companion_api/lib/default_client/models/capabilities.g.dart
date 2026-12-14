// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capabilities.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Capabilities _$CapabilitiesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'apiVersion',
      'companionVersion',
      'minAppVersion',
      'hermes',
      'features',
    ],
    disallowNullValues: const [
      'apiVersion',
      'companionVersion',
      'minAppVersion',
      'hermes',
      'features',
    ],
  );
  return Capabilities(
    apiVersion: Capabilities._read_apiVersion(json['apiVersion']),
    companionVersion: json['companionVersion'] as String,
    minAppVersion: json['minAppVersion'] as String,
    hermes: CapabilitiesHermes.fromJson(json['hermes'] as Map<String, dynamic>),
    features: CapabilitiesFeatures.fromJson(
      json['features'] as Map<String, dynamic>,
    ),
    additionalProperties:
        Capabilities._extras(json, 'additionalProperties') == null
        ? const {}
        : Capabilities._readExtras(
            Capabilities._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CapabilitiesToJson(Capabilities instance) =>
    <String, dynamic>{
      'apiVersion': ?Capabilities._write_apiVersion(instance.apiVersion),
      'companionVersion': instance.companionVersion,
      'minAppVersion': instance.minAppVersion,
      'hermes': instance.hermes.toJson(),
      'features': instance.features.toJson(),
    };
