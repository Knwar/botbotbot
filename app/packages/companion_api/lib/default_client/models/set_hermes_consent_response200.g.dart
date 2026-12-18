// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_hermes_consent_response200.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetHermesConsentResponse200 _$SetHermesConsentResponse200FromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['consents'],
    disallowNullValues: const ['consents'],
  );
  return SetHermesConsentResponse200(
    consents: (json['consents'] as List<dynamic>)
        .map((e) => HermesConsent.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        SetHermesConsentResponse200._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : SetHermesConsentResponse200._readExtras(
            SetHermesConsentResponse200._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SetHermesConsentResponse200ToJson(
  SetHermesConsentResponse200 instance,
) => <String, dynamic>{
  'consents': instance.consents.map((e) => e.toJson()).toList(),
};
