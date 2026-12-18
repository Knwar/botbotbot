// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fallbacks_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FallbacksUpdate _$FallbacksUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['fallbacks', 'bots'],
    requiredKeys: const ['fallbacks'],
    disallowNullValues: const ['fallbacks', 'bots'],
  );
  return FallbacksUpdate(
    fallbacks: (json['fallbacks'] as List<dynamic>)
        .map((e) => FallbackModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    bots: (json['bots'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$FallbacksUpdateToJson(FallbacksUpdate instance) =>
    <String, dynamic>{
      'fallbacks': instance.fallbacks.map((e) => e.toJson()).toList(),
      'bots': ?instance.bots,
    };
