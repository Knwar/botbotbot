// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_catalog.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginCatalog _$PluginCatalogFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['total', 'entries'],
    disallowNullValues: const ['total', 'entries'],
  );
  return PluginCatalog(
    total: PluginCatalog._read_total(json['total']),
    entries: (json['entries'] as List<dynamic>)
        .map((e) => PluginCatalogEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        PluginCatalog._extras(json, 'additionalProperties') == null
        ? const {}
        : PluginCatalog._readExtras(
            PluginCatalog._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PluginCatalogToJson(PluginCatalog instance) =>
    <String, dynamic>{
      'total': ?PluginCatalog._write_total(instance.total),
      'entries': instance.entries.map((e) => e.toJson()).toList(),
    };
