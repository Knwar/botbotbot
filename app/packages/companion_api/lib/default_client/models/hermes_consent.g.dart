// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_consent.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesConsent _$HermesConsentFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'granted'],
    disallowNullValues: const ['name', 'granted'],
  );
  return HermesConsent(
    name: HermesConsent._read_name(json['name']),
    granted: json['granted'] as bool,
    additionalProperties:
        HermesConsent._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesConsent._readExtras(
            HermesConsent._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesConsentToJson(HermesConsent instance) =>
    <String, dynamic>{
      'name': ?HermesConsent._write_name(instance.name),
      'granted': instance.granted,
    };
