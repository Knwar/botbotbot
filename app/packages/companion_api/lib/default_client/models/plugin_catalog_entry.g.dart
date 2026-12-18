// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_catalog_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginCatalogEntry _$PluginCatalogEntryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'title',
      'description',
      'tier',
      'category',
      'version',
      'docsUrl',
      'requiresEnv',
      'installed',
      'updateAvailable',
    ],
    disallowNullValues: const [
      'name',
      'title',
      'description',
      'tier',
      'category',
      'requiresEnv',
      'installed',
      'updateAvailable',
    ],
  );
  return PluginCatalogEntry(
    name: json['name'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    tier: json['tier'] as String,
    category: json['category'] as String,
    version: json['version'] as String?,
    docsUrl: json['docsUrl'] as String?,
    requiresEnv: (json['requiresEnv'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    installed: json['installed'] as bool,
    updateAvailable: json['updateAvailable'] as bool,
    additionalProperties:
        PluginCatalogEntry._extras(json, 'additionalProperties') == null
        ? const {}
        : PluginCatalogEntry._readExtras(
            PluginCatalogEntry._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PluginCatalogEntryToJson(PluginCatalogEntry instance) =>
    <String, dynamic>{
      'name': instance.name,
      'title': instance.title,
      'description': instance.description,
      'tier': instance.tier,
      'category': instance.category,
      'version': instance.version,
      'docsUrl': instance.docsUrl,
      'requiresEnv': instance.requiresEnv,
      'installed': instance.installed,
      'updateAvailable': instance.updateAvailable,
    };
