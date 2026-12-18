// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_server.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpServer _$McpServerFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'transport',
      'description',
      'enabledFor',
      'installedFor',
      'tools',
    ],
    disallowNullValues: const [
      'name',
      'enabledFor',
      'installedFor',
      'auth',
      'source',
    ],
  );
  return McpServer(
    name: json['name'] as String,
    transport: json['transport'] as String?,
    description: json['description'] as String?,
    enabledFor: (json['enabledFor'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    installedFor: (json['installedFor'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    tools: McpServer._read_tools(json['tools']),
    url: json['url'] as String?,
    command: json['command'] as String?,
    auth: McpServer._read_auth(json['auth']),
    source: McpServer._read_source(json['source']),
    plugin: json['plugin'] as String?,
    toolsInclude: (json['toolsInclude'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    toolsExclude: (json['toolsExclude'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        McpServer._extras(json, 'additionalProperties') == null
        ? const {}
        : McpServer._readExtras(
            McpServer._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$McpServerToJson(McpServer instance) => <String, dynamic>{
  'name': instance.name,
  'transport': instance.transport,
  'description': instance.description,
  'enabledFor': instance.enabledFor,
  'installedFor': instance.installedFor,
  'tools': McpServer._write_tools(instance.tools),
  'url': ?instance.url,
  'command': ?instance.command,
  'auth': ?McpServer._write_auth(instance.auth),
  'source': ?McpServer._write_source(instance.source),
  'plugin': ?instance.plugin,
  'toolsInclude': ?instance.toolsInclude,
  'toolsExclude': ?instance.toolsExclude,
};
