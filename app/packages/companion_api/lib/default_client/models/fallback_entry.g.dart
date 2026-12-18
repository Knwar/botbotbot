// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fallback_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FallbackEntry _$FallbackEntryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['provider', 'model', 'custom'],
    disallowNullValues: const ['provider', 'model', 'custom'],
  );
  return FallbackEntry(
    provider: json['provider'] as String,
    model: json['model'] as String,
    custom: json['custom'] as bool,
    additionalProperties:
        FallbackEntry._extras(json, 'additionalProperties') == null
        ? const {}
        : FallbackEntry._readExtras(
            FallbackEntry._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FallbackEntryToJson(FallbackEntry instance) =>
    <String, dynamic>{
      'provider': instance.provider,
      'model': instance.model,
      'custom': instance.custom,
    };
