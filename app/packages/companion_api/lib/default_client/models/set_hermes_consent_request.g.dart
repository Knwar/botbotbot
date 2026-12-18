// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_hermes_consent_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetHermesConsentRequest _$SetHermesConsentRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['granted'],
    requiredKeys: const ['granted'],
    disallowNullValues: const ['granted'],
  );
  return SetHermesConsentRequest(granted: json['granted'] as bool);
}

Map<String, dynamic> _$SetHermesConsentRequestToJson(
  SetHermesConsentRequest instance,
) => <String, dynamic>{'granted': instance.granted};
