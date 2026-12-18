// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_routing.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelRouting _$ModelRoutingFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['bot', 'fallbacks', 'routing'],
    disallowNullValues: const ['bot', 'fallbacks', 'routing'],
  );
  return ModelRouting(
    bot: json['bot'] as String,
    fallbacks: (json['fallbacks'] as List<dynamic>)
        .map((e) => FallbackEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    routing: ProviderRouting.fromJson(json['routing'] as Map<String, dynamic>),
    additionalProperties:
        ModelRouting._extras(json, 'additionalProperties') == null
        ? const {}
        : ModelRouting._readExtras(
            ModelRouting._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ModelRoutingToJson(ModelRouting instance) =>
    <String, dynamic>{
      'bot': instance.bot,
      'fallbacks': instance.fallbacks.map((e) => e.toJson()).toList(),
      'routing': instance.routing.toJson(),
    };
