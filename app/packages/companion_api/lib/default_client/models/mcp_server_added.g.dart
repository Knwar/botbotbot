// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_server_added.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpServerAdded _$McpServerAddedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['added', 'restartRequired'],
    disallowNullValues: const ['added', 'restartRequired'],
  );
  return McpServerAdded(
    added: (json['added'] as List<dynamic>).map((e) => e as String).toList(),
    restartRequired: json['restartRequired'] as bool,
    additionalProperties:
        McpServerAdded._extras(json, 'additionalProperties') == null
        ? const {}
        : McpServerAdded._readExtras(
            McpServerAdded._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$McpServerAddedToJson(McpServerAdded instance) =>
    <String, dynamic>{
      'added': instance.added,
      'restartRequired': instance.restartRequired,
    };
