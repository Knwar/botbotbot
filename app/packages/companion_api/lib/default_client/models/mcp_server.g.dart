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
    disallowNullValues: const ['name', 'enabledFor', 'installedFor'],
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
};
