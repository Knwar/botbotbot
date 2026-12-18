// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_tool_filter.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpToolFilter _$McpToolFilterFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['include', 'exclude', 'bots'],
    disallowNullValues: const ['bots'],
  );
  return McpToolFilter(
    include: (json['include'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    exclude: (json['exclude'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    bots: (json['bots'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$McpToolFilterToJson(McpToolFilter instance) =>
    <String, dynamic>{
      'include': ?instance.include,
      'exclude': ?instance.exclude,
      'bots': ?instance.bots,
    };
