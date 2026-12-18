// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'provider_routing_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProviderRoutingUpdate _$ProviderRoutingUpdateFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const [
      'sort',
      'only',
      'ignore',
      'order',
      'requireParameters',
      'denyDataCollection',
      'bots',
    ],
    disallowNullValues: const [
      'sort',
      'only',
      'ignore',
      'order',
      'requireParameters',
      'denyDataCollection',
      'bots',
    ],
  );
  return ProviderRoutingUpdate(
    sort: json['sort'] as String?,
    only: (json['only'] as List<dynamic>?)?.map((e) => e as String).toList(),
    ignore: (json['ignore'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    order: (json['order'] as List<dynamic>?)?.map((e) => e as String).toList(),
    requireParameters: json['requireParameters'] as bool?,
    denyDataCollection: json['denyDataCollection'] as bool?,
    bots: (json['bots'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$ProviderRoutingUpdateToJson(
  ProviderRoutingUpdate instance,
) => <String, dynamic>{
  'sort': ?instance.sort,
  'only': ?instance.only,
  'ignore': ?instance.ignore,
  'order': ?instance.order,
  'requireParameters': ?instance.requireParameters,
  'denyDataCollection': ?instance.denyDataCollection,
  'bots': ?instance.bots,
};
