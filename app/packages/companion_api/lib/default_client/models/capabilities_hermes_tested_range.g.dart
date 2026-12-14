// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capabilities_hermes_tested_range.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CapabilitiesHermesTestedRange _$CapabilitiesHermesTestedRangeFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['min', 'max', 'provisional'],
    disallowNullValues: const ['min', 'max', 'provisional'],
  );
  return CapabilitiesHermesTestedRange(
    min: json['min'] as String,
    max: json['max'] as String,
    provisional: json['provisional'] as bool,
    additionalProperties:
        CapabilitiesHermesTestedRange._extras(json, 'additionalProperties') ==
            null
        ? const {}
        : CapabilitiesHermesTestedRange._readExtras(
            CapabilitiesHermesTestedRange._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CapabilitiesHermesTestedRangeToJson(
  CapabilitiesHermesTestedRange instance,
) => <String, dynamic>{
  'min': instance.min,
  'max': instance.max,
  'provisional': instance.provisional,
};
