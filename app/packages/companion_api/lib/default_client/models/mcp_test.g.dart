// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_test.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpTest _$McpTestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['ok', 'error', 'tools'],
    disallowNullValues: const ['ok', 'tools'],
  );
  return McpTest(
    ok: json['ok'] as bool,
    error: json['error'] as String?,
    tools: (json['tools'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties: McpTest._extras(json, 'additionalProperties') == null
        ? const {}
        : McpTest._readExtras(McpTest._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$McpTestToJson(McpTest instance) => <String, dynamic>{
  'ok': instance.ok,
  'error': instance.error,
  'tools': instance.tools,
};
