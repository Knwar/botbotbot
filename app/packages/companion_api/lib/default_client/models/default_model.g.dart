// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'default_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DefaultModel _$DefaultModelFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['provider', 'model', 'providerName', 'bots'],
    disallowNullValues: const ['provider', 'model', 'providerName', 'bots'],
  );
  return DefaultModel(
    provider: json['provider'] as String,
    model: json['model'] as String,
    providerName: json['providerName'] as String,
    bots: (json['bots'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        DefaultModel._extras(json, 'additionalProperties') == null
        ? const {}
        : DefaultModel._readExtras(
            DefaultModel._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DefaultModelToJson(DefaultModel instance) =>
    <String, dynamic>{
      'provider': instance.provider,
      'model': instance.model,
      'providerName': instance.providerName,
      'bots': instance.bots,
    };
