// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_server_create.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpServerCreate _$McpServerCreateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'name',
      'url',
      'auth',
      'bearerToken',
      'command',
      'args',
      'env',
      'bots',
    ],
    requiredKeys: const ['name'],
    disallowNullValues: const [
      'name',
      'url',
      'auth',
      'bearerToken',
      'command',
      'args',
      'env',
      'bots',
    ],
  );
  return McpServerCreate(
    name: json['name'] as String,
    url: json['url'] as String?,
    auth: McpServerCreate._read_auth(json['auth']),
    bearerToken: json['bearerToken'] as String?,
    command: json['command'] as String?,
    args: (json['args'] as List<dynamic>?)?.map((e) => e as String).toList(),
    env: (json['env'] as Map<String, dynamic>?)?.map(
      (k, e) => MapEntry(k, e as String),
    ),
    bots: (json['bots'] as List<dynamic>?)?.map((e) => e as String).toList(),
  );
}

Map<String, dynamic> _$McpServerCreateToJson(McpServerCreate instance) =>
    <String, dynamic>{
      'name': instance.name,
      'url': ?instance.url,
      'auth': ?McpServerCreate._write_auth(instance.auth),
      'bearerToken': ?instance.bearerToken,
      'command': ?instance.command,
      'args': ?instance.args,
      'env': ?instance.env,
      'bots': ?instance.bots,
    };
