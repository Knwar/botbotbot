// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_connection.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesConnection _$HermesConnectionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'mode',
      'webUrl',
      'apiUrl',
      'version',
      'versionStanding',
      'signIn',
      'checks',
      'features',
      'bots',
      'consents',
    ],
    disallowNullValues: const [
      'mode',
      'apiUrl',
      'checks',
      'features',
      'bots',
      'consents',
    ],
  );
  return HermesConnection(
    mode: HermesConnection._read_mode(json['mode']),
    webUrl: json['webUrl'] as String?,
    apiUrl: json['apiUrl'] as String,
    version: json['version'] as String?,
    versionStanding: HermesConnection._read_versionStanding(
      json['versionStanding'],
    ),
    signIn: json['signIn'] == null
        ? null
        : HermesSignIn.fromJson(json['signIn'] as Map<String, dynamic>),
    checks: (json['checks'] as List<dynamic>)
        .map((e) => HermesCheck.fromJson(e as Map<String, dynamic>))
        .toList(),
    features: (json['features'] as List<dynamic>)
        .map((e) => HermesFeature.fromJson(e as Map<String, dynamic>))
        .toList(),
    bots: (json['bots'] as List<dynamic>)
        .map(
          (e) => HermesConnectionBotsItem.fromJson(e as Map<String, dynamic>),
        )
        .toList(),
    consents: (json['consents'] as List<dynamic>)
        .map((e) => HermesConsent.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        HermesConnection._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesConnection._readExtras(
            HermesConnection._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesConnectionToJson(HermesConnection instance) =>
    <String, dynamic>{
      'mode': ?HermesConnection._write_mode(instance.mode),
      'webUrl': instance.webUrl,
      'apiUrl': instance.apiUrl,
      'version': instance.version,
      'versionStanding': HermesConnection._write_versionStanding(
        instance.versionStanding,
      ),
      'signIn': instance.signIn?.toJson(),
      'checks': instance.checks.map((e) => e.toJson()).toList(),
      'features': instance.features.map((e) => e.toJson()).toList(),
      'bots': instance.bots.map((e) => e.toJson()).toList(),
      'consents': instance.consents.map((e) => e.toJson()).toList(),
    };
