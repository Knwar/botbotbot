// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capabilities_features.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CapabilitiesFeatures _$CapabilitiesFeaturesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'runs',
      'approvals',
      'clarify',
      'chatTransport',
      'push',
      'ntfyUrl',
    ],
    disallowNullValues: const [
      'runs',
      'approvals',
      'clarify',
      'chatTransport',
      'push',
      'hermes',
    ],
  );
  return CapabilitiesFeatures(
    runs: json['runs'] as bool,
    approvals: json['approvals'] as bool,
    clarify: json['clarify'] as bool,
    chatTransport: CapabilitiesFeatures._read_chatTransport(
      json['chatTransport'],
    ),
    push: CapabilitiesFeatures._read_push(json['push']),
    ntfyUrl: json['ntfyUrl'] as String?,
    hermes: (json['hermes'] as List<dynamic>?)
        ?.map((e) => HermesFeature.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        CapabilitiesFeatures._extras(json, 'additionalProperties') == null
        ? const {}
        : CapabilitiesFeatures._readExtras(
            CapabilitiesFeatures._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CapabilitiesFeaturesToJson(
  CapabilitiesFeatures instance,
) => <String, dynamic>{
  'runs': instance.runs,
  'approvals': instance.approvals,
  'clarify': instance.clarify,
  'chatTransport': ?CapabilitiesFeatures._write_chatTransport(
    instance.chatTransport,
  ),
  'push': ?CapabilitiesFeatures._write_push(instance.push),
  'ntfyUrl': instance.ntfyUrl,
  'hermes': ?instance.hermes?.map((e) => e.toJson()).toList(),
};
