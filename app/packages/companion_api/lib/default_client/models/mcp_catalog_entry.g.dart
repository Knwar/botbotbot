// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_catalog_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpCatalogEntry _$McpCatalogEntryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'description',
      'transport',
      'url',
      'auth',
      'docsUrl',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'description',
      'transport',
      'auth',
    ],
  );
  return McpCatalogEntry(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    transport: McpCatalogEntry._read_transport(json['transport']),
    url: json['url'] as String?,
    auth: McpCatalogEntry._read_auth(json['auth']),
    docsUrl: json['docsUrl'] as String?,
    additionalProperties:
        McpCatalogEntry._extras(json, 'additionalProperties') == null
        ? const {}
        : McpCatalogEntry._readExtras(
            McpCatalogEntry._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$McpCatalogEntryToJson(McpCatalogEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'transport': ?McpCatalogEntry._write_transport(instance.transport),
      'url': instance.url,
      'auth': ?McpCatalogEntry._write_auth(instance.auth),
      'docsUrl': instance.docsUrl,
    };
