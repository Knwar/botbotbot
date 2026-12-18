// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'provider_routing.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProviderRouting _$ProviderRoutingFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'sort',
      'only',
      'ignore',
      'order',
      'requireParameters',
      'denyDataCollection',
    ],
    disallowNullValues: const [
      'sort',
      'only',
      'ignore',
      'order',
      'requireParameters',
      'denyDataCollection',
    ],
  );
  return ProviderRouting(
    sort: json['sort'] as String,
    only: (json['only'] as List<dynamic>).map((e) => e as String).toList(),
    ignore: (json['ignore'] as List<dynamic>).map((e) => e as String).toList(),
    order: (json['order'] as List<dynamic>).map((e) => e as String).toList(),
    requireParameters: json['requireParameters'] as bool,
    denyDataCollection: json['denyDataCollection'] as bool,
    additionalProperties:
        ProviderRouting._extras(json, 'additionalProperties') == null
        ? const {}
        : ProviderRouting._readExtras(
            ProviderRouting._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ProviderRoutingToJson(ProviderRouting instance) =>
    <String, dynamic>{
      'sort': instance.sort,
      'only': instance.only,
      'ignore': instance.ignore,
      'order': instance.order,
      'requireParameters': instance.requireParameters,
      'denyDataCollection': instance.denyDataCollection,
    };
